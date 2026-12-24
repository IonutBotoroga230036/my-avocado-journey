class_name HouseChapter
extends Game
## Chapter 4. The landing, half past three in the afternoon.
##
## He has found the other half of himself. The garden is outside, the way out is downstairs, and in
## front of the stairs there is a gate. Together they are a ball, and a ball is good for a lot of
## things: for six vases in a row, for instance. That wakes up DUSTIN, who only wants them clean. They
## get away from him into the bathroom, learn what a bathtub is really for, and come back with powder.
## From then on it is about what he wants: a trail, an edge, and more than he can eat.

## Checkpoints. Restarting begins at the last one.
enum { ON_THE_LANDING, LOCKED_IN, WHITE, HALF_WAY, THE_HALL }

## What they are doing right now.
enum Step { NOTHING, HUG, STRIKE, FLEE, TUB, POWDER, WHITEN, DOOR, LEAD, DOWN, SOIL, EDGE, HALL, FEED, OPEN, FINISH }

const START := Vector3(-66.6, 0.05, -18.9)
const DOCK := Vector3(-72.0, 0.0, -26.7)
const BATH_IN := Vector3(-88.05, 0.0, -1.4)  ## behind the door
const TUB_AT := Vector3(-101.8, 1.9, 18.2)
const SHELF_AT := Vector3(-117.4, 13.5, 16.6)
const HEAPS: Array[Vector3] = [Vector3(-104.6, 0.0, 3.4), Vector3(-88.6, 0.0, 1.6)]  ## where the powder comes down
const DOOR_SPOT := Vector3(-94.4, 0.0, 3.4)  ## from here it is a good hit
const POT_AT := Vector3(-119.2, House.PLATFORM, -27.9)
const PLATFORM_IN := Vector3(-112.6, House.PLATFORM, -21.8)
const EDGE_AT := Vector3(-112.4, House.PLATFORM, -12.3)
const HALL_IN := Vector3(-92.4, House.HALL, -13.4)
const LAST_STAND := Vector3(-91.4, House.HALL, -24.6)  ## with the spoon
const SPINE_Z := House.SPINE  ## north of this is the gate, south of it the banister
const PINS := ["Pin1", "Pin2", "Pin3", "Pin4", "Pin5", "Pin6"]
const BIG := ["ShoeBench", "SideboardHall", "Umbrellas", "PlantHall", "SchoolBag"]  ## enough for him, and three are enough for us
const LIMES: Array[Vector3] = [Vector3(-72.0, 11.0, -28.6), Vector3(-81.0, 11.4, 12.4), Vector3(-104.6, -18.6, -12.0), Vector3(-62.0, House.HALL + 7.2, -9.4)]
const POWDER := Color(0.98, 0.97, 0.95)
const SOIL := Color(0.36, 0.24, 0.16)
const OLDER := 6.0
const CRACKS := 3  ## so often he has to run into the gate
const ENERGY := [100.0, 67.0, 34.0]  ## at the beginning of every stage

@onready var house: House = $Level

var step := Step.NOTHING
var hug: Hug
var trail: Trail
var vacuum: Vacuum
var films: HouseFilms
var pins: Array[VoxelBody] = []
var inside_him: DustBox
var visits := 0
var cracks := 0  ## in the gate

var _tried := 0.0
var _down := 0  ## pins
var _first_hit := -1.0
var _struck := false
var _quiet := 0.0
var _speaking: Node3D
var _people: Array[Dictionary] = []
var _busy := false
var _white := false  ## the powder is on the floor
var _broken := {}
var _mercy := 12.0
var _lines := 0
var _goodbye := false
var _dirt := 0.0
var _bark := 0.0
var _nowhere := 0.0  ## seconds that nobody has had the seed
var _mirror_seen := false


func _setup() -> void:
	number = 4
	VoxelBody.most_loose = 150
	VoxelBody.lowest = House.HALL - 12.0
	eye.camera.far = 200.0
	hero.can.bow = false
	hero.model.has_bow = false
	hero.push_limit = 9.0
	hug = Hug.new()
	hug.give(hero)
	hug.changed.connect(_hugged)
	hud.hugs = true
	hug.ball.smashed.connect(func(_many: int) -> void: Stats.add("smashed"))
	hug.other.batted.connect(_batted)
	hug.other.helpful = true
	hug.ball.hop = 13.4  # high enough for a step of these stairs, and for a robot
	trail = Trail.new()
	trail.may_lie = _may_be_dirty
	add_child(trail)
	vacuum = Vacuum.new()
	vacuum.hero = hero
	vacuum.hug = hug
	vacuum.trail = trail
	vacuum.level = house
	add_child(vacuum)
	vacuum.put(DOCK, -PI * 0.5)
	for n: String in ["Console", "Dock", "Doormat", "Radio", "Curtain"]:
		vacuum.ignore(house.body(n))
	vacuum.bumped.connect(_he_bumped)
	vacuum.stands_at_the_edge.connect(_he_stands_there)
	vacuum.pushed.connect(_he_was_pushed)
	vacuum.caught_him.connect(func() -> void:
		_robot(Story.V_BIG.pick_random()))
	vacuum.ate.connect(_he_ate)
	vacuum.opened.connect(_he_opened)
	hug.other.fear = vacuum
	vacuum.no_way_back = func(at: Vector3, way: Vector3) -> bool:
		return vacuum.stage == 1 and at.x < -84.5 and at.z < -12.0 and way.x < -0.45
	for n: String in PINS:
		var b := house.body(n)
		pins.append(b)
	house.turn_bath_door(0.62)
	house.body("Powder").damaged.connect(func(_b: VoxelBody, _lost: int) -> void: _powder_breaks.call_deferred())
	house.body("PlantBig").damaged.connect(func(b: VoxelBody, _lost: int) -> void:
		if b.count < b.start_count * 0.97:
			_pot_breaks.call_deferred())
	house.bath_leaf.knocked.connect(_door_was_hit)
	for n: String in BIG:
		house.body(n).damaged.connect(func(b: VoxelBody, _lost: int) -> void:
			if step == Step.FEED and b.count < b.start_count * 0.80:
				_break_big.call_deferred(b))
	_people = [{"who": Story.DUCK, "node": house.body("Duck"), "near": 7.5, "lines": Story.DUCK_SAYS, "ouch": Story.DUCK_OUCH, "from": Step.TUB, "until": Step.POWDER}]
	for p: Dictionary in _people:
		p.told = 0
		(p.node as VoxelBody).knocked.connect(_ouch.bind(p))
	for at in LIMES:
		Lime.put(self, hero, at)
	films = HouseFilms.new()
	films.game = self
	add_child(films)
	hide_sticker("bath", Vector3(-111.4, 12.6, -4.0))
	hide_sticker("mail", Vector3(-54.6, House.HALL + 1.3, -28.4))
	hide_sticker("duck", Vector3(-84.4, 1.0, 22.6))
	hero.freshness_changed.connect(func(v: float) -> void:
		if v < 40.0:
			_tell("fresh", Story.FRESH, 5.0))
	Save.reached(4, checkpoint)


func _open() -> void:
	stage = Stage.OPENING
	Sfx.tune("music_two")
	await films.opening()
	await hud.fade(true, 0.18)
	films.finish()
	_again()
	hud.fade(false, 0.35)


func _again() -> void:
	hud.card([], 0.0)
	stage = Stage.PLAY
	hero.browning = 0.14
	hud.fighting = true
	hud.reset_bars()
	if checkpoint >= LOCKED_IN:
		_no_more_vases()
	match checkpoint:
		LOCKED_IN:
			house.turn_bath_door(0.0)
			_start_at(BATH_IN + Vector3(0, 0.05, 2.0), PI * 0.75, Step.TUB)
			_awake()
			Sfx.tune("music_two")
		WHITE:
			house.turn_bath_door(1.5)
			_no_more_powder()
			_start_at(BATH_IN + Vector3(0.4, 0.05, 6.5), 0.0, Step.LEAD)
			_awake()
			_first_stage()
		HALF_WAY:
			house.turn_bath_door(1.5)
			_gate_is_gone()
			_start_at(PLATFORM_IN + Vector3.UP * 0.05, PI * 0.5, Step.SOIL)
			_second_stage()
		THE_HALL:
			house.turn_bath_door(1.5)
			_gate_is_gone()
			_start_at(HALL_IN + Vector3.UP * 0.05, -PI * 0.5, Step.FEED)
			_third_stage()
		_:
			_start_at(START, PI * 0.5, Step.HUG)
			Sfx.tune("music_two")


func _start_at(at: Vector3, yaw: float, first: Step) -> void:
	hero.place(at, yaw)
	hero.has_seed = true
	hero.model.has_seed = true
	seed_body.hold()
	hug.other.appear(at + Vector3(-1.2, 0.05, 1.8), Vector3.ZERO)
	_take_over(yaw, -0.18)
	_go(first)


func _reach(which: int) -> void:
	if which <= checkpoint:
		return
	checkpoint = which
	Save.reached(4, which)


# --- together, and apart ------------------------------------------------------------------------------

func _hugged(together: bool) -> void:
	if together:
		_told["hugged"] = 1
		if step == Step.HUG:
			_go(Step.STRIKE)
			hud.hint(Story.T_ROLL, 3.0)


## Only where somebody can clean it up, or he would never find the end of it.
func _may_be_dirty(at: Vector3) -> bool:
	if vacuum.stage == 1:
		return at.y < 2.4 and at.y > -1.0 and at.z < -7.2 and at.x > HouseWalls.WELL
	return vacuum.stage == 2 and at.x < House.TURN and at.y < House.PLATFORM + 2.4


func _carry_dirt() -> void:
	var rolling := hug.together()
	var at := hug.ball.global_position + Vector3.DOWN * HugBall.RADIUS if rolling else hero.global_position
	if rolling and trail.feed(at, hug.ball.on_ground()):
		if step == Step.WHITEN:
			_after_the_first_bath()
	var now := trail.dirt
	if not is_equal_approx(now, _dirt):
		_dirt = now
		hug.set_dirt(trail.color, now)


# --- the landing: six vases -----------------------------------------------------------------------------

func _watch_pins(delta: float) -> void:
	var down := 0
	for i in pins.size():
		var p := pins[i]
		if not is_instance_valid(p) or p.is_queued_for_deletion() or p.count < p.start_count * 0.8 or p.global_basis.y.y < 0.6:
			down += 1
	if down > _down:
		Stats.add("bowled", down - _down)
		_down = down
		if _first_hit < 0.0:
			_first_hit = 0.0
			_domino()
	if _first_hit >= 0.0:
		_first_hit += delta
	if _struck or _first_hit < 1.5:
		return
	if _down >= 5 or (_down >= 3 and _first_hit > 6.0):
		_struck = true
		_strike()
	elif _first_hit > 3.0:
		_nudge("again", Story.T_STRIKE, 3.0, 4.0)


## One good hit, and they do the rest themselves.
func _domino() -> void:
	var speed := hug.ball.linear_velocity if hug.together() else Vector3(-9, 0, 0)
	if hug.together() and hug.ball.boost > 0.0 or speed.length() > 15.0:
		var from := hero.global_position
		for p in pins:
			if not is_instance_valid(p) or p.is_queued_for_deletion():
				continue
			var away := (p.global_position - from) * Vector3(1, 0, 1)
			if away.length() > 7.5:
				continue
			p.sleeping = false
			p.linear_velocity += away.normalized() * randf_range(5.0, 8.0) + Vector3(-7.0, randf_range(3.0, 7.0), 0)
			p.angular_velocity += Vector3(randf_range(-4, 4), randf_range(-3, 3), randf_range(-4, 4))
			p.arm()
		Sfx.play_at("strike", Vector3(-86, 2, -18.9), 1.0)
		eye.shake(0.6)
	hit_stop(0.09)


func _strike() -> void:
	var all := _down >= PINS.size() and _first_hit < 3.2
	hud.clear_hint()
	_say(Story.O_STRIKE if all else Story.O_ONE_LEFT, Story.other_name())
	if all:
		found_sticker("strike")
	await get_tree().create_timer(1.5, false).timeout
	hud.say("")
	if stage != Stage.PLAY:
		return
	await _film(films.dustin_wakes_up)
	stage = Stage.PLAY
	_awake()
	vacuum.put(Vector3(-68.0, 0, -21.4), -PI * 0.75)
	vacuum.go(Vacuum.State.CHASE)
	vacuum._rest = 2.6
	hug.other.at_ease()
	hero.place(Vector3(-80.4, 0.05, -17.4), PI * 0.62)
	hug.other.appear(hero.global_position + Vector3(-0.6, 0.05, 1.9), Vector3.ZERO)
	_take_over(PI * 0.70, -0.16)
	_go(Step.FLEE)
	hud.hint(Story.T_RUN, 5.0)
	Sfx.tune("music_vacuum")


## He is up. His bar only shows when it is about him.
func _awake() -> void:
	vacuum.stage = 1
	vacuum.energy = ENERGY[0]
	vacuum.space = Rect2(-93.0, -27.3, 49.0, 16.8)
	vacuum.rounds = [Vector3(-60, 0, -13.0), Vector3(-86, 0, -12.6), Vector3(-88, 0, -25.4), Vector3(-66, 0, -26.0)]
	hud.boss = vacuum
	hud.boss_name = Story.DUSTIN
	if vacuum.state == Vacuum.State.ASLEEP:
		vacuum.put(Vector3(-82, 0, -14.0), PI)
		vacuum.go(Vacuum.State.CIRCLE)


func _no_more_vases() -> void:
	_struck = true
	for p in pins:
		if is_instance_valid(p):
			p.queue_free()
	pins.clear()


# --- the bathroom ------------------------------------------------------------------------------------------

func _in_the_bathroom() -> bool:
	return hero.global_position.z > -4.6 and hero.global_position.y > -1.0


func _shut_the_door() -> void:
	if _busy:
		return
	_busy = true
	await _film(films.door_falls_shut)
	_busy = false
	stage = Stage.PLAY
	_reach(LOCKED_IN)
	vacuum.in_reach = false
	_take_over(PI * 0.80, -0.2)
	_go(Step.TUB)
	Sfx.tune("music_two")
	hud.say("")
	_speaking = house.body("Duck")
	_chat(Story.DUCK, [Story.DUCK_AHOY])


func _look_into_the_mirror() -> void:
	if _busy or _mirror_seen:
		return
	_mirror_seen = true
	_busy = true
	await _film(films.the_mirror)
	_busy = false
	stage = Stage.PLAY
	hero.place(Vector3(-117.2, House.SHELF, 18.6), 0.0)
	hug.other.appear(Vector3(-117.4, House.SHELF, 20.6), Vector3.ZERO)
	_take_over(0.10, -0.22)
	_go(Step.POWDER)


func _powder_breaks() -> void:
	if _white or _busy or stage != Stage.PLAY:
		return
	_white = true
	_busy = true
	_hush()
	var tin := house.body("Powder")
	if is_instance_valid(tin):
		tin.crumble()
	Sfx.play("powder", 1.0)
	hit_stop(0.08)
	await _film(films.white_as_snow)
	_busy = false
	stage = Stage.PLAY
	hero.place(Vector3(-101.0, 0.05, 5.6), -PI * 0.5)
	hug.other.appear(hero.global_position + Vector3(0.8, 0.05, 1.9), Vector3.ZERO)
	_take_over(-PI * 0.42, -0.24)
	_go(Step.WHITEN)


## The heaps, without all the snow.
func pour_powder() -> void:
	if not trail.patches.is_empty():
		return
	for i in HEAPS.size():
		trail.patches.append(DirtPatch.pour(self, HEAPS[i], 4.2 if i == 0 else 3.5, POWDER, 0.55))


func _no_more_powder() -> void:
	_white = true
	_mirror_seen = true
	var tin := house.body("Powder")
	if is_instance_valid(tin):
		tin.queue_free()
	pour_powder()


func _after_the_first_bath() -> void:
	_go(Step.DOOR)
	_say(Story.O_WHITE, Story.other_name())
	await get_tree().create_timer(2.0, false).timeout
	if stage == Stage.PLAY and step == Step.DOOR:
		_speaking = null
		_chat(Story.other_name(), [Story.O_DOOR])


## He can throw at the handle as much as he likes.
func _door_was_hit(_speed: float) -> void:
	if step != Step.DOOR or stage != Stage.PLAY:
		return
	Sfx.play_at("clink", house.door_handle(), 1.0, 0.8)
	hud.hint(Story.T_WEAK, 4.0)


## The seed has arrived where it should.
func _batted(_goal: Vector3) -> void:
	Stats.add("passed")
	if step == Step.DOOR:
		_open_the_door()
	elif step == Step.FINISH:
		_the_button()


func _open_the_door() -> void:
	hug.other.at_ease()
	Sfx.play_at("clunk", house.door_handle(), 1.3, 0.8)
	Sfx.play_at("creak", house.door_handle(), 1.0, 0.9)
	eye.shake(0.4)
	hit_stop(0.12)
	house.turn_bath_door(1.5, 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.9, false).timeout
	if stage != Stage.PLAY:
		return
	if not hero.has_seed:
		hero._catch_seed()
	await _film(films.he_waits_outside)
	stage = Stage.PLAY
	hero.place(BATH_IN + Vector3(0.6, 0.05, 6.6), 0.0)
	hug.other.appear(hero.global_position + Vector3(-1.6, 0.05, 0.8), Vector3.ZERO)
	_take_over(0.0, -0.2)
	_reach(WHITE)
	_go(Step.LEAD)
	_first_stage()


# --- 1. the gate ----------------------------------------------------------------------------------------------

func _first_stage() -> void:
	vacuum.in_reach = true
	vacuum.stage = 1
	vacuum.energy = ENERGY[0] - (ENERGY[0] - ENERGY[1]) * cracks / CRACKS
	hud.boss_awake = true
	hero.browning = 0.18
	Sfx.tune("music_vacuum")
	Sfx.hurry(1.0)
	hud.hint(Story.T_ROLL_IN, 4.0)


func _he_bumped(speed: float, into: Object, at: Vector3) -> void:
	Stats.add("crashed")
	match vacuum.stage:
		1:
			if (into == house.body("Gate") or into == house.body("Banister") or at.x < -94.2) and speed > 9.0:
				_hit_the_gate(at)
			else:
				_robot(Story.V_BUMP[0])
				_tell("not there", Story.T_NOT_THERE, 3.0, 3)
		2:
			_robot(Story.V_BUMP[0])
		3:
			var b := into as VoxelBody
			if b and BIG.any(func(n: String) -> bool: return house.body(n) == b):
				_break_big(b)
			else:
				_robot(Story.V_BUMP[mini(_lines % 2, 1)])
				_lines += 1


func _hit_the_gate(at: Vector3) -> void:
	cracks += 1
	var gate := house.body("Gate") if at.z < SPINE_Z else house.body("Banister")
	vacuum.energy = ENERGY[0] - (ENERGY[0] - ENERGY[1]) * cracks / CRACKS
	hit_stop(0.10)
	eye.shake(0.7)
	Sfx.play_at("wood", at, 1.4, 0.8)
	gate.toughness = 1.0
	for i in 4:
		gate.carve(Vector3(-95.6, 2.0 + i * 2.6, at.z + randf_range(-1.6, 1.6)), 0.9, Vector3(-5, 2, 0))
	gate.toughness = 60.0
	if cracks < CRACKS:
		gate.rotation.z += 0.05
		vacuum.walks = 7.6 + 1.1 * cracks  # he is in a hurry now
		vacuum.eager = 0.6 * cracks
		_robot(Story.V_BUMP[mini(cracks - 1, 1)])
		hud.hint(Story.T_AGAIN, 4.0)
		_told.erase("lead")
		return
	await _film(films.the_gate_breaks)
	stage = Stage.PLAY
	_reach(HALF_WAY)
	hero.place(PLATFORM_IN + Vector3.UP * 0.05, PI * 0.5)
	hug.other.appear(hero.global_position + Vector3(0.4, 0.05, 1.9), Vector3.ZERO)
	_take_over(PI * 0.62, -0.22)
	_go(Step.SOIL)
	_second_stage()


func _gate_is_gone() -> void:
	_no_more_powder()
	trail.patches.clear()
	cracks = CRACKS
	house.open_the_stairs()
	var gate := house.body("Gate")
	if is_instance_valid(gate):
		gate.queue_free()


# --- 2. the edge ------------------------------------------------------------------------------------------------

func _second_stage() -> void:
	trail.wipe()
	trail.lasts = 30.0
	hug.set_dirt(POWDER, 0.0)
	vacuum.stage = 2
	vacuum.hits = 0
	vacuum.walks = 5.2  # there is not much room, and he remembers the stairs
	vacuum.eager = 0.0
	vacuum.energy = ENERGY[1]
	vacuum.in_reach = true
	vacuum.space = Rect2(-118.8, -27.2, 6.6, 16.9)
	vacuum.ledge = House.TURN
	vacuum.ledge_z = Vector2(House.SPINE, HouseWalls.SOUTH)
	vacuum.rounds = [Vector3(-117.8, 0, -10.8), Vector3(-115.2, 0, -11.4), Vector3(-115.4, 0, -19.6), Vector3(-117.8, 0, -18.8)]
	vacuum.put(Vector3(-117.4, House.PLATFORM, -11.4), PI * 0.5)
	vacuum.gentle = true  # he is still counting his wheels
	vacuum.go(Vacuum.State.CIRCLE)
	vacuum._rest = 6.0
	hud.boss = vacuum
	hud.boss_name = Story.DUSTIN
	hud.boss_awake = true
	hero.browning = 0.18
	Sfx.tune("music_vacuum")
	Sfx.hurry(1.05)
	hud.hint(Story.T_POT, 4.0)


func _pot_breaks() -> void:
	if not trail.patches.is_empty() or vacuum.stage != 2 or stage != Stage.PLAY:
		return
	var pot := house.body("PlantBig")
	if is_instance_valid(pot):
		pot.crumble()
	Sfx.play_at("crash", POT_AT + Vector3.UP * 2.0, 1.0, 1.2)
	Sfx.play_at("powder", POT_AT, 0.8, 0.7)
	trail.patches.append(DirtPatch.pour(self, POT_AT + Vector3(0.6, 0.0, 0.8), 3.9, SOIL, 0.8))
	Debris.puff(POT_AT + Vector3.UP * 2.0, SOIL, 40, 0.14, 6.0, Vector3.UP * 3.0)
	Lime.drop(self, hero, POT_AT + Vector3(2.4, 3.0, 2.4))
	hud.hint(Story.T_SOIL, 4.0)
	_speaking = null
	_chat(Story.WORM, Story.WORM_SAYS)
	vacuum.gentle = false  # that he did notice
	vacuum._rest = 5.0
	_go(Step.EDGE)


func _he_stands_there() -> void:
	_robot(Story.V_EDGE[mini(vacuum.hits, 1)])
	_told.erase("push")
	hud.hint(Story.T_PUSH, 4.0)


func _he_was_pushed(times: int) -> void:
	hit_stop(0.10)
	if times < 2:
		vacuum.energy = 50.0
		_robot(Story.V_PUSH)
		vacuum.nearly_falls()
		hud.hint(Story.T_NEARLY, 3.5)
		return
	vacuum.state = Vacuum.State.ACTING
	await _film(films.he_falls_again)
	stage = Stage.PLAY
	_reach(THE_HALL)
	hero.place(HALL_IN + Vector3.UP * 0.05, -PI * 0.5)
	_take_over(-PI * 0.5, -0.18)
	_go(Step.FEED)
	_third_stage()


# --- 3. the hall ---------------------------------------------------------------------------------------------------

func _third_stage() -> void:
	trail.wipe()
	hug.set_dirt(SOIL, 0.0)
	if hug.together():
		hug.break_up(Vector3.UP * 4.0)
	hug.may_hug = false
	hug.other.vanish()
	vacuum.stage = 3
	vacuum.gentle = false
	vacuum.fill = 0
	vacuum.walks = 7.6
	vacuum.energy = ENERGY[2]
	vacuum.in_reach = true
	vacuum.ledge = INF
	vacuum.space = Rect2(-91.6, -27.3, 48.0, 16.9)
	vacuum.rounds = [Vector3(-60, 0, -19), Vector3(-80, 0, -19)]
	if vacuum.rig.guest == null:
		vacuum.rig.put_in(another_half())
	vacuum.rig.dust = 0.05
	vacuum.put(Vector3(-66.0, House.HALL, -19.0), PI)
	vacuum.go(Vacuum.State.CHASE)
	vacuum._rest = 2.2
	hud.boss = vacuum
	hud.boss_name = Story.DUSTIN
	hud.boss_awake = true
	hud.thief = vacuum
	hero.browning = 0.18
	_mercy = 14.0
	Sfx.tune("music_vacuum")
	Sfx.hurry(1.1)
	hud.hint(Story.T_FEED, 5.0)
	_speaking = null
	_chat(Story.other_name(), Story.O_INSIDE)


## Somebody who looks just like him.
func another_half() -> HeroModel:
	var h := HeroModel.new()
	h.is_the_other = true
	h.spooned = true
	h.ready.connect(func() -> void:
		h.dress_as_the_other()
		h.spoon_in_hand = true
		h.panic = true)
	return h


func _break_big(b: VoxelBody) -> void:
	if _broken.has(b) or not is_instance_valid(b) or b.is_queued_for_deletion():
		return
	_broken[b] = true
	var at := b.global_position
	var what := b.kind
	eye.shake(0.5)
	hit_stop(0.07)
	Sfx.play_at("crash", at + Vector3.UP * 2.0, 1.1)
	b.crumble()
	var place := Vector3(clampf(at.x, -88.0, -47.0), House.HALL, clampf(at.z, -25.4, -12.4))
	var heap := DirtPatch.pour(self, place, 3.0, {"plant": SOIL, "metal": Color(0.42, 0.46, 0.60), "paper": Color(0.50, 0.68, 0.70)}.get(what, Color(0.72, 0.50, 0.30)), 0.9)
	vacuum.heaps.append(heap)
	if randf() < 0.6:
		Lime.drop(self, hero, at + Vector3.UP * 4.0)


func _he_ate() -> void:
	vacuum.energy = ENERGY[2] - 22.0 * vacuum.fill / vacuum.most
	Stats.add("fed_him")
	if vacuum.fill < vacuum.most:
		_robot(Story.V_EAT[mini(vacuum.fill - 1, 2)])
		_later(1.9, func() -> void:
			if step == Step.FEED:
				_speaking = null
				_chat(Story.other_name(), [Story.O_EATEN[mini(vacuum.fill - 1, 2)]]))
		return
	for heap in vacuum.heaps:
		if is_instance_valid(heap):
			heap.queue_free()
	vacuum.heaps.clear()
	vacuum.go(Vacuum.State.STUFFED)
	Sfx.play_at("beep", vacuum.global_position, 1.3, 0.5)
	_go(Step.OPEN)
	_robot(Story.V_FULL)
	hud.hint(Story.T_FULL, 5.0)


func _he_opened() -> void:
	hit_stop(0.12)
	vacuum.state = Vacuum.State.ACTING
	await _film(films.out_again)
	stage = Stage.PLAY
	hud.thief = null
	vacuum.energy = 8.0
	vacuum.put(Vector3(-52.0, House.HALL, -19.0), PI)
	vacuum.go(Vacuum.State.CHASE)
	vacuum._rest = 1.6
	hero.place(HALL_IN + Vector3(1.0, 0.05, -2.6), -PI * 0.5)
	if not hero.has_seed:
		hero._catch_seed()
	hug.other.appear(LAST_STAND + Vector3.UP * 0.05, Vector3.ZERO)
	_take_over(-PI * 0.38, -0.15)
	_go(Step.FINISH)
	hug.other.get_ready(LAST_STAND, vacuum.rig.button_place(), vacuum)
	hud.hint(Story.T_FINISH, 6.0)


func _the_button() -> void:
	vacuum.energy = 0.0
	Sfx.music(false)
	hit_stop(0.2)
	stage = Stage.LEAVING
	hud.fighting = false
	hud.boss_awake = false
	hud.task = ""
	hud.exit_point = Vector3.INF
	hud.clear_hint()
	hero.controllable = false
	await films.good_night()
	await films.four_o_clock()
	films.finish()
	Save.reached(5)
	Sfx.tune("music_home")
	hud.cinema(false)
	_show_receipt()


func _after_the_end() -> void:
	if _goodbye:
		super()
		return
	_goodbye = true
	receipt.queue_free()
	receipt = null
	hud.card([Story.CONTINUED, tr(Story.CHAPTER_LINE) % [5, tr(Story.CHAPTERS[4].name)], "", tr(Story.ANY_KEY)], 0.0, true)


# --- losing is a place -----------------------------------------------------------------------------------------------

func _lose() -> void:
	if stage != Stage.PLAY or step < Step.LEAD or overripe:
		super()
		return
	visits += 1
	hero.controllable = false
	hud.fighting = false
	hud.boss_awake = false
	stage = Stage.OPENING
	_hush()
	hud.clear_hint()
	hud.exit_point = Vector3.INF
	Engine.time_scale = 0.35
	Sfx.music(false)
	Sfx.play("lose")
	Playtest.write("sucked in")
	if hug.together():
		hug.break_up(Vector3.UP * 5.0)
	await get_tree().create_timer(1.0, true, false, true).timeout
	Engine.time_scale = 1.0
	await films.in_he_goes()
	films.finish()
	if inside_him == null:
		inside_him = DustBox.new()
		add_child(inside_him)
		inside_him.left.connect(_out_again)
		if visits == 1:
			hide_sticker("dust", DustBox.AT + Vector3(-12.4, 1.0, 4.6))
	_move_to(inside_him)
	vacuum.process_mode = Node.PROCESS_MODE_DISABLED
	house.visible = false
	hero.best_freshness = maxf(hero.best_freshness - OLDER, 50.0)
	hero.revive(36.0)
	hero.model.panic = false
	hero.model.visible = true
	hug.may_hug = true
	inside_him.enter(hero)
	hug.other.appear(hero.global_position + Vector3(1.4, 0.1, 1.2), Vector3.ZERO)
	hero.set_physics_process(true)
	hero.browning = 0.0
	stage = Stage.PLAY
	eye.distance = 4.8
	eye.height = 1.6
	hud.thief = null
	_take_over(-PI * 0.5, -0.10)
	hud.fighting = true
	hud.task = Story.TASK_DUST
	Sfx.tune("music_sneak")
	hud.fade(false, 0.8)
	await get_tree().create_timer(0.8, false).timeout
	if inside_him.active:
		_speaking = inside_him.bunny
		_chat(Story.BUNNY, Story.BUNNY_SAYS[mini(visits - 1, Story.BUNNY_SAYS.size() - 1)])


func _move_to(where: Level) -> void:
	level = where
	eye.level = where
	seed_body.level = where


## He hiccuped.
func _out_again() -> void:
	_hush()
	stage = Stage.OPENING
	hero.controllable = false
	hud.fighting = false
	await hud.fade(true, 0.35, Color(1.0, 0.95, 0.82))
	inside_him.visible = false
	house.visible = true
	_move_to(house)
	Debris.bounds = AABB(house.bounds.position, house.bounds.size + Vector3.UP * 40.0)
	Debris.floors = house.height_at
	vacuum.process_mode = Node.PROCESS_MODE_PAUSABLE
	eye.distance = 7.0
	eye.height = 2.3
	stage = Stage.PLAY
	if hug.together():
		hug._part()
	if not hero.has_seed:
		hero._catch_seed()
	hud.fighting = true
	hud.boss_awake = true
	match vacuum.stage:
		1:
			hero.place(BATH_IN + Vector3(0.6, 0.05, 6.6), 0.0)
			hug.other.appear(hero.global_position + Vector3(-1.6, 0.05, 0.8), Vector3.ZERO)
			_take_over(0.0, -0.2)
			vacuum.go(Vacuum.State.CIRCLE)
			Sfx.tune("music_vacuum")
			hud.task = Story.TASK_LEAD
		2:
			var patches := trail.patches.duplicate()
			var before := vacuum.hits
			hero.place(PLATFORM_IN + Vector3.UP * 0.05, PI * 0.5)
			hug.other.appear(hero.global_position + Vector3(0.4, 0.05, 1.9), Vector3.ZERO)
			_take_over(PI * 0.62, -0.22)
			_second_stage()
			trail.patches = patches
			vacuum.gentle = patches.is_empty()
			vacuum.hits = before
			vacuum.energy = 67.0 if before == 0 else 50.0
			_go(Step.SOIL if patches.is_empty() else Step.EDGE)
		3:
			hero.place(HALL_IN + Vector3.UP * 0.05, -PI * 0.5)
			_take_over(-PI * 0.5, -0.18)
			if step == Step.FINISH:
				hug.other.appear(LAST_STAND + Vector3.UP * 0.05, Vector3.ZERO)
				hug.other.get_ready(LAST_STAND, vacuum.rig.button_place(), vacuum)
			else:
				hug.may_hug = false
				hug.other.vanish()
				hud.thief = vacuum
				if vacuum.state != Vacuum.State.STUFFED:
					vacuum.put(Vector3(-60.0, House.HALL, -19.0), PI)
					vacuum.go(Vacuum.State.CHASE)
			vacuum._rest = 3.0
			Sfx.tune("music_vacuum")
			_go(step)
	hero.browning = 0.18
	hero._safe = 2.0
	hud.fade(false, 0.5, Color(1.0, 0.95, 0.82))


# --- who says what ------------------------------------------------------------------------------------------------------

## His voice goes on top of everything else, and does not wait for an answer.
func _robot(text: String) -> void:
	_bark = Story.reading_time(tr(text)) + 0.3
	_talk += 1
	_talking = false
	hud.next_key = ""
	hud.talk(Story.DUSTIN, text)
	Sfx.play_at("robot", vacuum.global_position + Vector3.UP, 1.1)


func _later(seconds: float, what: Callable) -> void:
	await get_tree().create_timer(seconds, false).timeout
	if stage == Stage.PLAY:
		what.call()


func _say(text: String, who := "") -> void:
	super(text, who)
	_bark = 0.0
	if who == Story.DUSTIN:
		Sfx.play_at("robot", vacuum.global_position + Vector3.UP, 1.1)
	if who == "" or not is_instance_valid(_speaking):
		return
	if _speaking is VoxelBody:
		(_speaking as VoxelBody).wobble(0.30)


func _ouch(_speed: float, p: Dictionary) -> void:
	if stage != Stage.PLAY:
		return
	(p.node as VoxelBody).wobble(1.0)
	Sfx.play_at("squeak", (p.node as Node3D).global_position, 1.0, 0.8)
	_speaking = p.node
	_chat(p.who, [(p.ouch as Array).pick_random()])


func _meet_people(delta: float) -> void:
	_quiet -= delta
	if _talking or _quiet > 0.0 or _bark > 0.0:
		return
	for p: Dictionary in _people:
		if p.told >= (p.lines as Array).size() or step < int(p.get("from", 0)) or step > int(p.get("until", 99)):
			continue
		var gap := hero.global_position.distance_to((p.node as Node3D).global_position)
		if p.who == Story.DUCK and p.told == 0:
			gap = 0.0 if _in_the_bathroom() and _tried > 1.0 else 99.0
		if gap < float(p.near):
			var lines: Array = p.lines[p.told]
			p.told += 1
			_quiet = 6.0
			_speaking = p.node
			_chat(p.who, lines)
			return


# --- one step after the other ---------------------------------------------------------------------------------------------

func _go(next: Step) -> void:
	step = next
	_tried = 0.0
	hud.exit_point = Vector3.INF
	match step:
		Step.HUG, Step.STRIKE: hud.task = Story.TASK_GATE
		Step.TUB, Step.POWDER, Step.WHITEN: hud.task = Story.TASK_DIRT
		Step.DOOR: hud.task = Story.TASK_DOOR
		Step.LEAD: hud.task = Story.TASK_LEAD
		Step.SOIL, Step.EDGE: hud.task = Story.TASK_STAIRS
		Step.FEED, Step.OPEN: hud.task = Story.TASK_FULL
		Step.FINISH: hud.task = Story.TASK_END


func _point_at(at: Vector3, label: String) -> void:
	hud.exit_point = at
	hud.exit_label = label


## A hint that comes back when he is still stuck after a while.
func _nudge(key: String, text: String, seconds := 5.0, again := 14.0) -> void:
	if int(_told.get(key, 0)) == 0 or (_tried > again and not hud._hint_time > 0.0):
		_told[key] = int(_told.get(key, 0)) + 1
		_tried = 0.0
		hud.hint(text, seconds)


## The film with everything black at the end of it, like in the other chapters.
func _film(what: Callable) -> void:
	stage = Stage.OPENING
	_hush()
	hero.controllable = false
	hero.velocity = Vector3.ZERO
	hud.fighting = false
	hud.boss_awake = false
	hud.exit_point = Vector3.INF
	hud.clear_hint()
	if hug.together():
		hug._part()
	hug.other.at_ease()
	await what.call()
	await hud.fade(true, 0.2)
	films.finish()
	hud.fighting = true
	hud.fade(false, 0.3)


func _follow_steps(delta: float) -> void:
	_tried += delta
	var at := hero.global_position
	var rolling := hug.together()
	hud.exit_point = Vector3.INF
	match step:
		Step.HUG:
			_nudge("hug", Story.T_HUG, 8.0, 8.0)
		Step.STRIKE:
			_watch_pins(delta)
			if not _struck:
				_point_at(Vector3(-85.6, 6.6, -18.9), Story.MARK_STRIKE)
				if not rolling:
					_nudge("hug", Story.T_HUG, 4.0, 4.0)
				elif _tried > 2.2:
					_nudge("strike", Story.T_STRIKE, 5.0, 7.0)
		Step.FLEE:
			_point_at(Vector3(-91.6, 3.2, -5.6), Story.MARK_IN_HERE)
			_nudge("run", Story.T_RUN, 5.0, 6.0)
			if at.z > -3.4 and at.y < 3.0:
				_shut_the_door()
		Step.TUB:
			_climb_the_tub(at, rolling)
		Step.POWDER:
			var tin := house.body("Powder")
			if is_instance_valid(tin):
				_point_at(tin.global_position + Vector3.UP * 6.6, Story.MARK_POWDER)
			_nudge("powder", Story.T_POWDER, 5.0, 7.0)
		Step.WHITEN:
			_point_at(HEAPS[0] + Vector3.UP * 1.8, Story.MARK_ROLL)
			_nudge("roll in", Story.T_ROLL_IN, 6.0, 7.0)
		Step.DOOR:
			_watch_the_door(at, rolling)
		Step.LEAD:
			_watch_the_trail()
		Step.SOIL:
			_point_at(POT_AT + Vector3.UP * 8.0, Story.MARK_POT)
			_nudge("pot", Story.T_POT, 4.0, 7.0)
		Step.EDGE:
			_watch_the_edge(at, rolling)
		Step.FEED:
			_watch_the_hall(delta, at)
		Step.OPEN:
			_point_at(vacuum.global_position + Vector3.UP * 5.2, Story.MARK_HIT)
			_nudge("full", Story.T_FULL, 4.0, 6.0)
			hud.exit_label = Story.MARK_HIT
		Step.FINISH:
			_mercy_lime(delta, at)
			_point_at(hug.other.global_position + Vector3.UP * 2.9, Story.MARK_CATCH)
			_nudge("finish", Story.T_FINISH, 5.0, 6.0)
			if hug.other.state == OtherHalf.State.FOLLOW:
				hug.other.get_ready(LAST_STAND, vacuum.rig.button_place(), vacuum)


func _climb_the_tub(at: Vector3, rolling: bool) -> void:
	var in_tub := absf(at.x - TUB_AT.x) < 12.4 and absf(at.z - TUB_AT.z) < 6.0
	if at.y > House.SHELF - 0.6 and at.x < -113.0 and hero.is_on_floor() or (at.y > House.SHELF - 0.4 and at.x < -114.4 and rolling and hug.ball.on_ground()):
		_look_into_the_mirror()
		return
	if in_tub and at.y < 12.0:
		_point_at(SHELF_AT + Vector3.UP * 2.0, Story.MARK_POWDER)
		if not rolling:
			_nudge("tub", Story.T_TUB, 6.0, 6.0)
		else:
			_nudge("higher", Story.T_TUB if _tried < 1.0 else Story.T_HIGHER, 4.0, 7.0)
	else:
		_point_at(Vector3(-95.4, 7.6 if at.y < 6.0 else 10.6, 8.6 if at.y < 6.0 else 13.0), Story.MARK_TUB)
		_nudge("steps", Story.T_STEPS, 5.0, 12.0)


func _watch_the_door(at: Vector3, rolling: bool) -> void:
	if rolling:
		_point_at(DOOR_SPOT + Vector3.UP * 2.8, Story.MARK_CATCH)
		_nudge("let go", Story.T_LET_GO, 5.0, 6.0)
		return
	if hug.other.state == OtherHalf.State.FOLLOW:
		hug.may_hug = _tried > 99.0
		hug.other.get_ready(DOOR_SPOT, house.door_handle())
	_point_at(hug.other.global_position + Vector3.UP * 2.7, Story.MARK_CATCH)
	if hero.has_seed or at.distance_to(DOOR_SPOT) < 14.0:
		_nudge("pass", Story.T_PASS, 6.0, 8.0)


func _watch_the_trail() -> void:
	hug.may_hug = true
	if vacuum.state == Vacuum.State.FOLLOW:
		return
	if trail.dirt < 0.12:
		if _in_the_bathroom():
			_point_at(HEAPS[1] + Vector3.UP * 1.8, Story.MARK_ROLL)
			_nudge("roll in %d" % cracks, Story.T_ROLL_IN, 5.0, 8.0)
		else:
			_point_at(Vector3(-88.05, 3.0, -5.6), Story.MARK_POWDER)
	else:
		_point_at(Vector3(-94.6, 5.4, -24.9), Story.MARK_GATE)
		_nudge("lead %d" % cracks, Story.T_LEAD, 5.0, 9.0)


func _watch_the_edge(at: Vector3, _rolling: bool) -> void:
	hug.may_hug = true
	if at.y < House.PLATFORM - 2.0:  # too far
		_point_at(Vector3(-113.0, House.PLATFORM + 2.4, -12.3), Story.MARK_UP)
		return
	if vacuum.state == Vacuum.State.EDGE:
		_point_at(vacuum.global_position + Vector3(-4.6, 2.6, 0), Story.MARK_BACK)
		_nudge("push", Story.T_PUSH, 4.0, 5.0)
	elif vacuum.state == Vacuum.State.FOLLOW or vacuum.state == Vacuum.State.SLIP:
		pass
	elif trail.dirt < 0.12:
		if not trail.patches.is_empty():
			_point_at(trail.patches[0].global_position + Vector3.UP * 1.8, Story.MARK_ROLL)
		_nudge("soil %d" % vacuum.hits, Story.T_SOIL, 4.0, 8.0)
	else:
		_point_at(EDGE_AT + Vector3.UP * 1.8, Story.MARK_EDGE)
		_nudge("edge %d" % vacuum.hits, Story.T_EDGE, 5.0, 8.0)


func _watch_the_hall(delta: float, at: Vector3) -> void:
	_mercy_lime(delta, at)
	hud.thief_label = ""
	if vacuum.state in [Vacuum.State.EAT, Vacuum.State.RUSH, Vacuum.State.AIM] or not vacuum.heaps.is_empty():
		if vacuum.state == Vacuum.State.AIM:
			_tell("dodge", Story.T_DODGE, 2.5, 2)
			if randf() < delta * 0.5:
				_robot(Story.V_AIM.pick_random())
		return
	var next: VoxelBody = null
	for n: String in BIG:
		var b := house.body(n)
		if b and not _broken.has(b) and (next == null or b.global_position.distance_to(at) < next.global_position.distance_to(at)):
			next = b
	if next:
		_point_at(next.global_position + Vector3.UP * 6.4, Story.MARK_BREAK)
	_nudge("feed", Story.T_FEED, 5.0, 12.0)


func _mercy_lime(delta: float, at: Vector3) -> void:
	_mercy -= delta
	if hero.freshness < 30.0 and _mercy <= 0.0:
		_mercy = 22.0
		if get_tree().get_nodes_in_group("limes").all(func(l: Lime) -> bool: return l._life == INF):
			var p := (at + Vector3(randf_range(-9, 9), 0, randf_range(-6, 6))).clamp(Vector3(-92, House.HALL, -28), Vector3(-42, House.HALL + 3.0, -9))
			Lime.drop(self, hero, p + Vector3.UP * 6.0)


# --- every frame ----------------------------------------------------------------------------------------------------------

## With so many hands in the game somebody has to make sure that it never ends up in nobody's.
func _look_for_the_seed(delta: float) -> void:
	var lost := not hero.has_seed and seed_body.state == seed_body.State.HELD and not hug.other.holding and hug.other.state != OtherHalf.State.BAT
	_nowhere = _nowhere + delta if lost else 0.0
	if _nowhere > 2.5:
		_nowhere = 0.0
		Playtest.write("the seed was nowhere")
		hero._catch_seed()


func _physics_process(_delta: float) -> void:
	if stage == Stage.PLAY and (inside_him == null or not inside_him.active):
		_carry_dirt()


func _process(delta: float) -> void:
	super(delta)
	if _bark > 0.0:
		_bark -= delta
		if _bark <= 0.0 and not _talking:
			hud.say("")
	if vacuum.stage == 1:
		vacuum.in_reach = not _in_the_bathroom()
	if stage == Stage.PLAY and level == house and not house.has_inside(hero.global_position) and not hug.together():
		hero.global_position = house.back_inside(hero.global_position)
		hero.velocity = Vector3.ZERO
	house.mirror.on = _in_the_bathroom() and hero.global_position.x < -100.0
	if stage != Stage.PLAY:
		hud.tags = []
		return
	_look_for_the_seed(delta)
	if inside_him != null and inside_him.active:
		hud.exit_point = Vector3.INF
		hud.tags = []
		return
	_follow_steps(delta)
	_meet_people(delta)
	hud.tags = []
	if not hug.together() and hug.may_hug and hug.other.visible and hug.other.state == OtherHalf.State.FOLLOW and step in [Step.HUG, Step.WHITEN, Step.LEAD, Step.SOIL, Step.EDGE]:
		hud.tags.append([hug.other.global_position + Vector3.UP * 2.3, "{swap} " + tr("Hug"), hug.other.global_position.distance_to(hero.global_position) < 9.0])
	if vacuum.state == Vacuum.State.FOLLOW and vacuum._t < 0.05 and _bark <= 0.0:
		_robot(Story.V_TRAIL.pick_random())
