class_name RoomChapter
extends Game
## Chapter 3. The kid's room, eight in the morning.
##
## Somebody seven years old found him on the doorstep, hung his seed into a glass of water like two
## others before, put him to bed in the doll's house and went to school. The other two are dry by now.
## So he puts a fridge magnet into the hole and climbs: tacks in the wall, along the shelf, over the
## books, to the window sill. With the seed back he
## needs the remote of the big truck, because nothing else gets that door open, and the remote is on
## top of the wardrobe. That is what popcorn is for. And while he is up there, somebody with very
## big cheeks finds his seed.

## Checkpoints. Restarting begins at the last one.
enum { TUCKED_IN, ON_THE_SHELF, HIS_SEED, HUNGRY, THE_TRUCK }

## What he is doing right now. Every step has a place to look at, and most have a hint.
enum Step { NOTHING, FIND, PULL, FLING, VISIT, TACKS, LADDER, SHELF, ACROSS, SILL, SWAP, POPCORN, WARM, POP, PUSH, FIGHT, TRUCK }

const STOVE := Vector3(-35.35, 1.62, 9.2)  ## in the doll's kitchen. A fridge magnet does not mind
const LADDER_AT := Vector3(14.9, 14.4, 31.2)  ## next to the end of the shelf
const LAUNCH_PAD := Vector3(-17.0, 0.0, -17.6)  ## in front of the wardrobe: a good place to pop
const ROUNDS := [
	[Vector3(-5.6, 0.2, 9.4), Vector3(-5.6, 0.2, -10.0), Vector3(3.6, 0.2, -10.2), Vector3(3.6, 0.2, 9.6)],
	[Vector3(23.6, 0.2, -10.0), Vector3(14.4, 0.2, -10.0), Vector3(14.6, 0.2, -4.0), Vector3(23.6, 0.2, -4.4)],
	[Vector3(-7.6, 0.2, 10.6), Vector3(18.6, 0.2, 10.6), Vector3(18.6, 0.2, 6.4), Vector3(-7.6, 0.2, 6.2)]]
const KERNELS: Array[Vector3] = [Vector3(11.0, 0.6, 7.0), Vector3(11.6, 0.6, 9.4), Vector3(9.6, 0.6, 8.4)]
const POP_LIFT := 35.0  ## enough for the wardrobe
const REMOTE_UP := Vector3(-21.4, 24.0, -27.4)  ## on top of the wardrobe
const REMOTE_DOWN := Vector3(-5.6, 0.0, -6.0)
const LIMES: Array[Vector3] = [Vector3(-34.4, 1.3, 11.4), Vector3(15.6, 7.6, 26.4), Vector3(31.8, 21.2, 26.2), Vector3(22.4, 10.0, -26.6)]  ## the doll's kitchen, the nightstand, the bookshelf, the desk
const FALLS_ASLEEP := Vector3(-4.0, 0, 5.0)  ## in the shade
const NAP := 28.0  ## energy the hamster gets back while he is away
const OLDER := 6.0  ## and what that costs him
const HEATING := Rect2(36.0, -5.2, 3.4, 16.4)  ## x and z of the radiator

@onready var room: KidsRoom = $Level

var step := Step.NOTHING
var pocket: Pocket
var magnet: PocketMagnet
var kernels: Array[PocketKernel] = []
var robots: Array[TinRobot] = []
var people: Array[Dictionary] = []
var piano: ToyPiano
var hamster: Hamster
var films: RoomFilms
var remote: VoxelBody
var stick: VoxelBody  ## the red one
var truck: Truck
var stash: UnderBed
var cheek: Cheek
var visits := 0
var in_glass := false  ## his seed still hangs in the glass

var _socket: Node3D  ## holds it there
var _picks: MeshInstance3D
var _quiet := 0.0
var _tower := {}  ## where the blocks were
var _fell := false
var _tipping := false
var _busy := false
var _burnt := 0.0
var _tried := 0.0  ## seconds he has been trying the same step
var _shoe_broken := false
var _calling := false
var _mercy := 12.0
var _launched := false
var _pad: MeshInstance3D  ## a chalk ring on the floor


func _setup() -> void:
	number = 3
	VoxelBody.most_loose = 120
	eye.camera.far = 230.0  # there is a lot to see out of this window
	hero.can.bow = false
	hero.model.has_bow = false
	hero.push_limit = 12.0
	pocket = Pocket.new()
	pocket.give(hero)
	hud.pocket = pocket
	magnet = PocketMagnet.new()
	magnet.position = STOVE
	add_child(magnet)
	magnet.rotation = Vector3(0, PI * 0.5, 0)
	magnet.freeze = true  # it sticks
	pocket.changed.connect(func(what: PocketItem) -> void:
		if what == magnet and step == Step.FIND:
			_found_the_magnet())
	_draw_pad()
	await Loading.breath()
	for at in KERNELS:
		var k := PocketKernel.new()
		k.position = at
		k.lift = POP_LIFT
		k.fuse = 7.0  # the first one waits a bit longer
		add_child(k)
		k.behave(room.is_hot)
		kernels.append(k)
	for i in ROUNDS.size():
		var way: Array[Vector3] = []
		way.assign(ROUNDS[i])
		robots.append(TinRobot.wind_up(room, hero, way))
		await Loading.breath()
	for n: String in ["BlockA", "BlockV", "BlockO", "BlockC", "BlockA2", "BlockD", "BlockO2"]:
		_tower[room.body(n)] = room.body(n).global_position
		room.body(n).knocked.connect(_topple)
	room.body("CarRed").unbreakable = true  # the first thing he ever pulls has to survive that
	_spread_tacks()
	_hang_up_seed()
	_people_of_this_room()
	await Loading.breath()
	piano = ToyPiano.complete(room, room.body("ToyPiano"), hero)
	piano.played_the_tune.connect(func() -> void: found_sticker("song"))
	await room.finish_building()  # the small things need something to stand on right away
	hide_sticker("space", room.body("Mobile").global_position + Vector3(2.6, -6.6, -2.2))
	hide_sticker("corn", Vector3(15.5, 1.25, 9.0), room.body("KernelBag"))
	for at: Vector3 in LIMES:
		Lime.put(self, hero, at)
	room.body("Rocket").knocked.connect(_launch)
	films = RoomFilms.new()
	films.game = self
	add_child(films)
	await Loading.breath()
	truck = Truck.park(room)
	truck.going.connect(func() -> void:
		if stage == Stage.PLAY and hero.has_seed and truck.has_on_board(hero):
			_leave())
	truck.at_the_door.connect(_at_the_door)
	truck.started.connect(func() -> void: hud.hint(Story.K_YOUR_SEED if not hero.has_seed else Story.K_HOLD_ON, 4.0))
	remote = room.make("room/remote", REMOTE_UP, 0.075, VoxelBody.Anchor.FLOOR, "stone")
	remote.unbreakable = true
	hamster = Hamster.new()
	hamster.room = room
	hamster.hero = hero
	hamster.pocket = pocket
	hamster.visible = false
	hamster.position = Vector3(0, -40, 0)
	add_child(hamster)
	await Loading.breath()
	hamster.ate.connect(_it_ate)
	hamster.burst.connect(func() -> void:
		_told["full of it"] = 1
		_tell("belly", Story.K_BELLY, 3.0, 2)
		if randf() < 0.55:
			Lime.drop.call_deferred(self, hero, hamster.global_position + Vector3.UP * 3.0))
	hamster.phase_changed.connect(_next_phase)
	hamster.is_full.connect(func(full_now: bool) -> void:
		if full_now:
			_tell("full", Story.K_FULL, 3.0, 3)
		else:
			_tell("hungry", Story.K_HUNGRY, 3.0, 3))
	hamster.cracked.connect(func() -> void: _tell("crack", Story.K_CRACK, 2.5, 2))
	hamster.breathes_in.connect(func() -> void: _tell("breath", Story.K_BREATH, 3.5, 3))
	hamster.full.connect(_the_last_bite)
	var shoe := room.body("Shoe")
	shoe.damaged.connect(func(b: VoxelBody, _lost: int) -> void:
		Sfx.play_at("jingle", b.global_position, 0.5, 1.2)
		if not _shoe_broken and b.count < b.start_count * 0.965:
			_shoe_broken = true
			_break_the_bank.call_deferred(b))
	hero.freshness_changed.connect(func(v: float) -> void:
		if v < 45.0:
			_tell("fresh", Story.FRESH, 5.0))
	pocket.popped.connect(func() -> void: _tell("float", Story.K_FLOAT, 2.5, 2))
	Save.reached(3, checkpoint)


func _open() -> void:
	stage = Stage.OPENING
	Sfx.tune("music_home")
	await films.opening()
	await hud.fade(true, 0.18)
	films.finish()
	_again()
	hud.fade(false, 0.35)


func _again() -> void:
	hud.card([], 0.0)
	stage = Stage.PLAY
	hero.browning = 0.16
	hud.fighting = true
	hud.reset_bars()
	match checkpoint:
		ON_THE_SHELF:
			_start_at(Vector3(11.6, KidsRoom.SHELF_TOP, 28.2), PI * 0.5, Step.SHELF)
			_wake_robots()
			var near := 0
			for t in VoxelBody.loose_ones():
				if t.has_meta("sharp") and near < 5:  # he brought some
					near += 1
					t.global_position = Vector3(10.0 + near * 0.45, KidsRoom.SHELF_TOP + 0.5, 30.6)
		HIS_SEED:
			_start_at(Vector3(36.6, KidsRoom.SILL_TOP, -2.4), PI * 0.5, Step.POPCORN, true)
			_wake_robots()
		HUNGRY:
			_take_out()
			put_remote_down()
			_start_at(Vector3(17.0, 0.2, 12.6), PI * 0.25, Step.FIGHT)
			_fight()
			return
		THE_TRUCK:
			put_remote_down()
			_start_at(Vector3(6.0, 0.2, 10.0), PI * 0.2, Step.TRUCK, true)
			_after_the_fight()
		_:
			_start_at(KidsRoom.WAKE, -PI * 0.5, Step.FIND)
	Sfx.tune("music_room")


# --- the hamster --------------------------------------------------------------------------------

func _fight() -> void:
	stage = Stage.PLAY
	_reach(HUNGRY)
	_go(Step.FIGHT)
	hud.task = Story.TASK_HAMSTER
	hero.has_seed = false
	hero.model.has_seed = false
	hero.model.panic = false
	seed_body.swallow()
	hamster.visible = true
	hamster.global_position = Hamster.DEN
	hamster.rotation.y = -2.4
	hamster.reset_physics_interpolation()
	hud.boss = hamster
	hud.boss_name = Story.HAMSTER
	hud.boss_awake = true
	hud.thief = hamster
	hud.thief_label = Story.MARK_CHEEK
	hud.reset_bars()
	hero.browning = 0.2
	_mercy = 12.0
	for kernel in kernels:
		kernel.fuse = 5.5
	Sfx.tune("music_hamster")
	Sfx.hurry(1.0)
	hamster.start_fight()
	hud.hint(Story.K_FEED, 6.0)


func _it_ate(what: String) -> void:
	if what == "cold":
		_tell("cold", Story.K_COLD, 4.0, 3)


func _next_phase(phase: int) -> void:
	if phase == 2:
		await get_tree().create_timer(2.4, false).timeout
		if stage != Stage.PLAY:
			return
		await _film(films.into_the_ball)
		hamster._go(Hamster.State.ROLL)
		hamster._rest = 1.0
		hero._safe = 1.5
		stage = Stage.PLAY
		hud.boss_awake = true
		var to := hamster.global_position - hero.global_position
		_take_over(atan2(-to.x, -to.z))
		hud.hint(Story.K_BALL, 5.0)
		Sfx.hurry(1.05)
	else:
		hamster.lose_ball()
		await get_tree().create_timer(1.6, false).timeout
		hud.hint(Story.K_FURIOUS, 4.0)
		Sfx.hurry(1.1)


func _the_last_bite() -> void:
	hamster.state = Hamster.State.WAIT
	Sfx.music(false)
	_hush()
	stage = Stage.OPENING
	hero.controllable = false
	hud.fighting = false
	hud.boss_awake = false
	hud.exit_point = Vector3.INF
	hud.clear_hint()
	await films.one_more()
	films.finish()
	_into_the_cheek()


## Inside. There is a lot of room, actually.
func _into_the_cheek() -> void:
	if cheek == null:
		cheek = Cheek.new()
		add_child(cheek)
		cheek.full.connect(_enough)
	_move_to(cheek)
	hamster.process_mode = Node.PROCESS_MODE_DISABLED
	room.dim(true, 0.5)
	hero.set_physics_process(true)
	hero.has_seed = false
	hero.model.has_seed = false
	hero.browning = 0.0
	if pocket.inside:
		pocket._spit_out(Vector3.UP * 3.0)
	pocket.last = null
	hud.boss_awake = false
	hud.boss = null
	cheek.enter(hero)
	stage = Stage.PLAY
	eye.distance = 5.4
	eye.height = 1.9
	hud.thief = null
	hud.task = Story.TASK_CHEEK
	_take_over(-PI * 0.5, -0.12)
	hud.fighting = true
	hud.hint(Story.L_FETCH, 3.0)
	Sfx.tune("music_sneak")
	hud.fade(false, 0.5)


func _enough() -> void:
	await get_tree().create_timer(0.5, false).timeout
	hud.blink(Color(1.0, 0.98, 0.90), 1.2)
	Sfx.music(false)
	cheek.visible = false
	_move_to(room)
	room.dim(false)
	hamster.process_mode = Node.PROCESS_MODE_PAUSABLE
	eye.distance = 7.0
	eye.height = 2.3
	pocket.last = magnet
	await _film(films.too_much)
	_reach(THE_TRUCK)
	stage = Stage.PLAY
	_go(Step.TRUCK)
	_after_the_fight()
	var to := Truck.PARK - hero.global_position
	_take_over(atan2(-to.x, -to.z))


## Everything stops, something plays, and then it is dark for a moment.
func _film(what: Callable) -> void:
	stage = Stage.OPENING
	_hush()
	hero.controllable = false
	hero.velocity = Vector3.ZERO
	hud.fighting = false
	hud.boss_awake = false
	hud.exit_point = Vector3.INF
	hud.clear_hint()
	await what.call()
	await hud.fade(true, 0.2)
	films.finish()
	hud.fighting = true
	hud.fade(false, 0.3)


## It sleeps. For a very long time, probably.
func _after_the_fight() -> void:
	hud.boss = null
	hud.thief = null
	hud.boss_awake = false
	hero.browning = 0.05
	hud.task = Story.TASK_TRUCK
	if not hamster.visible:
		hamster.visible = true
		hamster.global_position = room.nearest_walkable(FALLS_ASLEEP)
		hamster.rotation.y = PI * 0.92
		hamster.rig.cheeks = 0.55
		popcorn_everywhere(hamster.global_position, false)
	hamster._go(Hamster.State.SLEEP)
	Sfx.tune("music_room")


## Popcorn. In the bed, in the shoes, behind the wardrobe. They will find some at Easter.
func popcorn_everywhere(from: Vector3, flying := true) -> void:
	var fine := VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/toys/popcorn.vox"), 0.030)
	var coarse := VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/toys/popcorn_small.vox"), 0.060)
	var space := get_world_3d().direct_space_state
	for i in 110:
		var piece := MeshInstance3D.new()
		piece.mesh = fine if i < 30 else coarse  # nobody counts the ones in the corners
		piece.material_override = VoxelBody.MATERIAL
		piece.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		piece.scale = Vector3.ONE * randf_range(0.7, 1.35)
		add_child(piece)
		var far := randf_range(1.6, 4.4) if i < 36 else randf_range(4.0, 26.0)
		var a := randf() * TAU
		var spot := (from + Vector3(cos(a) * far, 0, sin(a) * far)).clamp(room.bounds.position + Vector3.ONE, room.bounds.end - Vector3.ONE)
		var ray := PhysicsRayQueryParameters3D.create(Vector3(spot.x, 22.0, spot.z), Vector3(spot.x, -1.0, spot.z), 0b11)
		var hit := space.intersect_ray(ray)
		spot.y = (hit.position.y if hit else 0.0) + 0.42
		piece.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		if not flying:
			piece.global_position = spot
			continue
		var high := randf_range(3.0, 11.0)
		var start := from + Vector3.UP * 2.6
		var turn := Vector3(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7))
		create_tween().tween_method(func(k: float) -> void:
			piece.global_position = start.lerp(spot, k) + Vector3.UP * high * 4.0 * k * (1.0 - k)
			piece.rotation = turn * k, 0.0, 1.0, randf_range(0.9, 1.7))


# --- losing is a place ------------------------------------------------------------------------------

func _lose() -> void:
	if stage != Stage.PLAY or step != Step.FIGHT or overripe:
		super()
		return
	visits += 1
	hero.controllable = false
	hud.fighting = false
	hud.boss_awake = false
	stage = Stage.OPENING
	_hush()
	Engine.time_scale = 0.35
	Sfx.music(false)
	Sfx.play("lose")
	await get_tree().create_timer(1.1, true, false, true).timeout
	Engine.time_scale = 1.0
	if hamster.in_ball:
		hamster.visible = false
		await hud.fade(true, 0.4)
	else:
		await films.not_breakfast()
		films.finish()
	Playtest.write("eaten by the hamster")
	if stash == null:
		stash = UnderBed.new()
		add_child(stash)
		stash.left.connect(_out_again)
	if visits == 1:
		hide_sticker("sock", UnderBed.AT + Vector3(-9.4, 0.9, -3.9))
	_move_to(stash)
	hamster.process_mode = Node.PROCESS_MODE_DISABLED
	room.dim(true)
	hero.best_freshness = maxf(hero.best_freshness - OLDER, 60.0)
	hero.revive(36.0)
	hero.model.panic = false
	stash.enter(hero)
	if get_tree().get_nodes_in_group("limes").filter(func(l: Lime) -> bool: return l.global_position.z < -100.0).is_empty():
		Lime.put(self, hero, UnderBed.AT + UnderBed.LIME)
	hero.set_physics_process(true)
	hero.browning = 0.0
	stage = Stage.PLAY
	eye.distance = 4.6  # it is low in here
	eye.height = 1.5
	hud.thief = null
	hud.seed_matters = false
	_take_over(-PI * 0.5, -0.10)
	hud.fighting = true
	hud.task = Story.TASK_STASH
	Sfx.tune("music_sneak")
	hud.fade(false, 0.8)
	_sock_talks()


func _move_to(where: Level) -> void:
	level = where
	eye.level = where
	seed_body.level = where


func _sock_talks() -> void:
	await get_tree().create_timer(0.8, false).timeout
	if stash != null and stash.active:
		_chat(Story.SOCK, Story.SOCK_SAYS[mini(visits - 1, Story.SOCK_SAYS.size() - 1)], stash.sock)


## Back into the light. The hamster had a snack in the meantime.
func _out_again() -> void:
	_hush()
	stage = Stage.OPENING
	hero.controllable = false
	hud.fighting = false
	await hud.fade(true, 0.35, Color(1.0, 0.95, 0.82))
	stash.visible = false
	_move_to(room)
	room.dim(false)
	hamster.process_mode = Node.PROCESS_MODE_PAUSABLE
	hamster.visible = true
	hamster.global_position = room.nearest_walkable(Hamster.DEN)
	hamster.rest(NAP)
	hero.place(room.nearest_walkable(Vector3(16.0, 0, 18.0)) + Vector3.UP * 0.05, PI * 0.2)
	stage = Stage.PLAY
	hero.browning = 0.2
	eye.distance = 7.0
	eye.height = 2.3
	var to := hamster.global_position - hero.global_position
	_take_over(atan2(-to.x, -to.z))
	hero._safe = 2.0
	hud.thief = hamster
	hud.seed_matters = true
	hud.task = Story.TASK_HAMSTER
	hud.fighting = true
	hud.boss_awake = true
	Sfx.tune("music_hamster")
	Sfx.hurry([1.0, 1.05, 1.1][hamster.phase - 1])
	hud.fade(false, 0.5, Color(1.0, 0.95, 0.82))


# --- the way out ------------------------------------------------------------------------------------

## From the top of the wardrobe to the floor. The red stick is as big as he is.
func put_remote_down() -> void:
	if stick:
		return
	remote.global_position = REMOTE_DOWN
	remote.rotation = Vector3(0, 0.35, 0)
	remote.reset_physics_interpolation()
	stick = room.make("room/stick", remote.global_transform * Vector3(1.2, 0.82, 0.3), 0.085, VoxelBody.Anchor.FLOOR, "wood", 0.35)
	stick.unbreakable = true
	for part: VoxelBody in [stick, remote]:  # nobody has to be that precise
		part.knocked.connect(func(_speed: float) -> void: _hit_the_stick())
	var target := Node3D.new()
	target.position = Vector3(0, 1.2, 0)
	stick.add_child(target)
	pocket.goals = [target]


func _hit_the_stick() -> void:
	if step != Step.TRUCK or truck.is_moving() or stage != Stage.PLAY:
		return
	Sfx.play_at("click", stick.global_position, 1.2, 0.8)
	Sfx.play_at("beep", stick.global_position, 0.8, 1.2)
	var t := create_tween()
	t.tween_property(stick, "rotation:x", 0.5, 0.1)
	t.tween_property(stick, "rotation:x", 0.32, 0.2)
	truck.start()


func _at_the_door() -> void:
	if stage != Stage.PLAY:
		return
	if hero.has_seed and truck.has_on_board(hero):
		_leave()
		return
	Sfx.play_at("clunk", Vector3(-38, 4, -18.9), 1.3, 0.7)
	eye.shake(0.5)
	truck.back_off()
	hud.hint(Story.NEED_SEED if truck.has_on_board(hero) else Story.K_GET_ON, 4.0)


func _leave() -> void:
	stage = Stage.LEAVING
	hud.fighting = false
	hud.task = ""
	hud.exit_point = Vector3.INF
	hud.clear_hint()
	Sfx.music(false)
	await films.through_the_door()
	films.finish()
	Save.reached(4)
	Sfx.tune("music_home")
	hud.cinema(false)
	_show_receipt()


func _after_the_end() -> void:
	_next(4)


## Eight big pieces, and none of them stays where it is.
func break_the_door() -> void:
	var door := room.door
	if not is_instance_valid(door):
		return
	var g := door.grid
	const ACROSS := 2
	const UP := 4
	for i in ACROSS:
		for j in UP:
			var from := Vector3i(g.nx * i / ACROSS, g.ny * j / UP, 0)
			var size := Vector3i(g.nx * (i + 1) / ACROSS, g.ny * (j + 1) / UP, g.nz) - from
			var part := VoxelGrid.create(size, g.palette)
			for z in size.z:
				for y in size.y:
					for x in size.x:
						# Wood does not break in straight lines.
						var edge := mini(mini(x, size.x - 1 - x), mini(y, size.y - 1 - y))
						if edge > 2 or randf() < 0.35 + 0.22 * edge:
							part.cells[part.index(x, y, z)] = g.cells[g.index(from.x + x, from.y + y, z)]
			var b := VoxelBody.new()
			b.kind = "wood"
			b.setup(part, door.voxel, VoxelBody.Anchor.LOOSE, Vector3(0.5, 0.5, 0.5))
			b.transform = door.global_transform * Transform3D(Basis.IDENTITY, door.origin + (Vector3(from) + Vector3(size) * 0.5) * door.voxel)
			room.add_body(b)
			b.finish_job()
			b.add_collision_exception_with(room.west)  # for the physics that wall has no hole in it
			b.linear_velocity = Vector3(-26.0 + j * 5.0, 5.0 + j * 1.5, (i - 0.5) * randf_range(8.0, 16.0))
			b.angular_velocity = Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-7, 7))
	door.queue_free()
	var frame := room.body("DoorFrame")
	if frame:
		frame.carve(Vector3(-39, 4.0, -13.6), 1.6, Vector3(-6, 1, 0))
	Debris.puff(Vector3(-39, 5, -18.9), Color("f4efe4"), 70, 0.18, 11.0, Vector3(-6, 4, 0))


func _watch_truck(at: Vector3) -> void:
	var on := truck.has_on_board(hero)
	if truck.is_moving():
		hud.exit_point = Vector3.INF
		if truck.state == Truck.State.DRIVING and on and not hero.has_seed:
			_tell("seed now", Story.K_YOUR_SEED, 3.0, 9)
		return
	if not on:
		_point_at(truck.bed() + Vector3.UP * 2.4, Story.MARK_GET_ON)
		if hero.has_seed and at.distance_to(truck.bed()) < 8.0:
			_nudge("load", Story.L_LIGHT, 5.0, 8.0)
	elif not hero.has_seed:
		_nudge("call him", Story.NEED_SEED, 4.0, 6.0)
	else:
		_point_at(stick.global_position + Vector3.UP * 3.0, Story.MARK_STICK)
		_nudge("stick", Story.K_STICK, 5.0, 7.0)


## Up there he only has to walk into it.
func _breakfast() -> void:
	if _busy:
		return
	_busy = true
	if pocket.inside:
		pocket._spit_out(Vector3.UP * 3.0)
	await _film(films.breakfast)
	_busy = false
	hero.global_position = REMOTE_UP + Vector3(1.6, 0.05, 0.4)
	hero.reset_physics_interpolation()
	_fight()
	var to := hamster.global_position - hero.global_position
	_take_over(atan2(-to.x, -to.z), -0.5)


## What to do next, one thing at a time, as long as he has not done it once.
func _watch_fight(delta: float, at: Vector3) -> void:
	_mercy -= delta
	if hero.freshness < 30.0 and _mercy <= 0.0:
		_mercy = 22.0
		if get_tree().get_nodes_in_group("limes").all(func(l: Lime) -> bool: return l._life == INF):
			Lime.drop(self, hero, room.nearest_walkable(at + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))) + Vector3.UP * 4.0)
	hud.exit_point = Vector3.INF
	var k := pocket.inside as PocketKernel
	if hamster.phase == 2:
		if hamster.in_ball and pocket.inside != magnet:
			_nudge("magnet", Story.K_MAGNET, 4.0, 7.0)
		return
	if k == null:
		if not _told.has("full of it") or _tried > 9.0:
			_point_at(KERNELS[0] + Vector3.UP * 1.4, Story.MARK_POPCORN)
	elif not k.hot:
		_point_at(KidsRoom.BEAM + Vector3.UP * 1.8, Story.MARK_HOT)
	elif not k.is_up():
		_tell("feed", Story.K_THROW_IT, 3.0, 3)
	hud.thief_label = Story.MARK_FULL if hamster.has_enough() else (Story.MARK_FEED if k and k.hot and not k.is_up() else Story.MARK_CHEEK)


func _start_at(at: Vector3, yaw: float, first: Step, with_seed := false) -> void:
	hero.place(at, yaw)
	if with_seed:
		_take_out()
		hero.has_seed = true
		hero.model.has_seed = true
		seed_body.hold()
		magnet.global_position = at + Vector3(-0.8, 0.8, 1.6)
		pocket.last = magnet
	else:
		hero.has_seed = false
		hero.model.has_seed = false
		if first != Step.FIND and pocket.inside != magnet:
			pocket.put_in(magnet)
	_take_over(yaw, -0.14)
	_go(first)


func _reach(which: int) -> void:
	if which <= checkpoint:
		return
	checkpoint = which
	Save.reached(3, which)


# --- what is in this room ---------------------------------------------------------------------

## In the tin and next to it. Pulled by a magnet they fly points first.
func _spread_tacks() -> void:
	var tin := room.body("TackTin").global_position
	var looks := ["room/tack_red", "room/tack_yellow", "room/tack_blue"]
	for i in 10:
		var a := i * 2.4
		var at := tin + Vector3(cos(a) * 0.75, 0.5 + 0.35 * (i / 3), sin(a) * 0.75)
		if i > 6:
			at = tin + Vector3(-1.4 + (i - 7) * 1.6, 0.5, 2.6 + 0.3 * (i % 2))
		var t := room.make(looks[i % 3], at, 0.042, VoxelBody.Anchor.LOOSE, "metal", a)
		t.set_meta("sharp", true)
		t.unbreakable = true


## Three toothpicks and a glass of water. Everybody has done this once.
func _hang_up_seed() -> void:
	in_glass = true
	_socket = Node3D.new()
	_socket.position = KidsRoom.GLASSES[2] + Vector3(0, 2.36, 0)
	add_child(_socket)
	_picks = MeshInstance3D.new()
	_picks.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/room/three_picks.vox"), 0.045)
	_picks.material_override = VoxelBody.MATERIAL
	_picks.position = KidsRoom.GLASSES[2] + Vector3(0, 2.42, 0)
	add_child(_picks)
	seed_body.steal(_socket)
	seed_body.visible = true


func _take_out() -> void:
	if not in_glass:
		return
	in_glass = false
	_picks.queue_free()


## It hops out of the glass, and the toothpicks fly.
func _free_the_seed() -> void:
	if not in_glass:
		return
	_take_out()
	var at := _socket.global_position
	Sfx.play_at("splash", at, 0.7, 1.4)
	Sfx.play_at("cork", at, 0.7, 1.2)
	Debris.puff(at, Color("9fd4f0"), 26, 0.07, 4.5, Vector3.UP * 4.0)
	Debris.puff(at, Color("e8c88c"), 9, 0.08, 4.0, Vector3.UP * 3.0)
	seed_body.pop(at + Vector3.UP * 0.3, Vector3.UP * 4.0)
	seed_body.hop_to(hero)
	_tell("swap", Story.K_SWAP, 7.0, 2)


## Everybody in here who has something to say. `lines` are conversations, one for every visit.
func _people_of_this_room() -> void:
	people = [
		{"who": Story.DOMINO, "node": room.body("Puppy"), "near": 10.0, "lines": Story.DOMINO_SAYS, "ouch": Story.DOMINO_OUCH, "until": Step.SILL},
		{"who": Story.BUTTON, "node": room.body("Astronaut"), "near": 4.2, "lines": Story.BUTTON_SAYS, "ouch": Story.BUTTON_OUCH},
		{"who": Story.LAST_YEAR, "node": room.get_node("Glass1"), "near": 4.6, "lines": Story.LAST_YEAR_SAYS, "from": Step.SILL},
		{"who": Story.LAST_YEAR, "node": room.get_node("Glass1"), "near": 9.0, "lines": Story.THE_DOOR_SAYS, "from": Step.POPCORN}]
	for p: Dictionary in people:
		p.told = 0
		if p.has("ouch"):
			(p.node as VoxelBody).knocked.connect(_ouch.bind(p))


func _ouch(_speed: float, p: Dictionary) -> void:
	if stage != Stage.PLAY:
		return
	(p.node as VoxelBody).wobble(1.0)
	Sfx.play_at("squeak", (p.node as Node3D).global_position, 0.7, 1.2)
	_remark(p.who, (p.ouch as Array).pick_random(), p.node, 3.0)


func _meet_people(delta: float) -> void:
	_quiet -= delta
	if _talking or _quiet > 0.0:
		return
	for p: Dictionary in people:
		if p.told >= (p.lines as Array).size() or step < int(p.get("from", 0)) or step > int(p.get("until", 99)):
			continue
		if hero.global_position.distance_to((p.node as Node3D).global_position) < float(p.near):
			_listen_to(p)
			return


func _listen_to(p: Dictionary) -> void:
	var lines: Array = p.lines[p.told]
	p.told += 1
	_quiet = 5.0 + 14.0 * int(p.told > 1)
	_chat(p.who, lines, p.node)


## Whoever talks moves a bit, so everybody knows who it is.
func _say(text: String, who := "") -> void:
	super(text, who)
	if who == "" or not is_instance_valid(_speaking):
		return
	if _speaking is VoxelBody:
		(_speaking as VoxelBody).wobble(0.30)
	else:
		var t := create_tween()
		t.tween_property(_speaking, "rotation:z", 0.16, 0.10)
		t.tween_property(_speaking, "rotation:z", -0.12, 0.14)
		t.tween_property(_speaking, "rotation:z", 0.0, 0.12)


## Ready for launch since last summer. The room is not.
func _launch(_speed: float) -> void:
	var rocket := room.body("Rocket")
	if _launched or stage != Stage.PLAY or rocket == null:
		return
	_launched = true
	var pad := rocket.global_position
	Sfx.play_at("engine", pad, 1.0, 1.5)
	Sfx.play_at("fire", pad, 1.0, 0.8)
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		rocket.global_position = pad + Vector3(randf_range(-0.05, 0.05), 1.95 * k * k, randf_range(-0.05, 0.05))
		Debris.puff(rocket.global_position + Vector3.UP * 0.3, [Color("f2efe8"), Color("ffb454"), Color("d9d4ca")].pick_random(), 2, 0.17, 3.0, Vector3.DOWN * 2.0), 0.0, 1.0, 1.5)
	t.tween_callback(func() -> void:
		Sfx.play_at("tock", pad + Vector3.UP * 8.0, 1.5, 0.7)
		eye.shake(0.4)
		Debris.puff(pad + Vector3.UP * 8.8, Color("f7efe4"), 14, 0.12, 4.0, Vector3.DOWN * 3.0))
	t.tween_property(rocket, "global_position", pad, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		Sfx.play_at("clunk", pad, 1.3, 0.8)
		rocket.wobble(1.0))
	t.tween_interval(0.8)
	t.tween_callback(func() -> void:
		_launched = false
		if stage == Stage.PLAY and not _talking:
			_chat(Story.BUTTON, [Story.BUTTON_LAUNCH], room.body("Astronaut")))


func _wake_robots() -> void:
	for i in robots.size():
		if is_instance_valid(robots[i]):
			robots[i].wake_up(0.5 + i * 0.6)


## He was saving for the moon.
func _break_the_bank(shoe: VoxelBody) -> void:
	var at := shoe.global_position
	if not shoe.is_queued_for_deletion():
		shoe.crumble()
	Sfx.play_at("glass", at, 1.2)
	Sfx.play_at("jingle", at, 1.2, 0.8)
	for i in 9:
		var c := room.make("room/coin", at + Vector3(randf_range(-0.8, 0.8), 1.2 + i * 0.22, randf_range(-0.5, 0.5)), 0.048, VoxelBody.Anchor.LOOSE, "metal")
		c.toughness = 4.0
		c.linear_velocity = Vector3(randf_range(-4, 4), randf_range(3, 7), randf_range(-6, 0))
		c.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	Lime.drop(self, hero, at + Vector3.UP * 1.5)
	if stage == Stage.PLAY:
		_tell("bank", Story.K_BANK, 4.0)


# --- one step after the other -------------------------------------------------------------------

func _go(next: Step) -> void:
	step = next
	_tried = 0.0
	magnet.wants_to_fly = step == Step.ACROSS
	hud.exit_point = Vector3.INF
	match step:
		Step.FIND, Step.PULL: hud.task = Story.TASK_SEED
		Step.POPCORN: hud.task = Story.TASK_REMOTE


func _point_at(at: Vector3, label: String) -> void:
	hud.exit_point = at
	hud.exit_label = label


## A hint that comes back when he is still stuck after a while.
func _nudge(key: String, text: String, seconds := 5.0, again := 14.0) -> void:
	if int(_told.get(key, 0)) == 0 or (_tried > again and not hud._hint_time > 0.0):
		_told[key] = int(_told.get(key, 0)) + 1
		_tried = 0.0
		hud.hint(text, seconds)


func _follow_steps(delta: float) -> void:
	_tried += delta
	var at := hero.global_position
	var has_magnet := pocket.inside == magnet
	match step:
		Step.FIND:
			_point_at(magnet.global_position + Vector3.UP * 1.3, Story.MARK_MAGNET)
			if (at.distance_to(magnet.global_position) < 6.5 and at.y < 2.6) or _tried > 20.0:
				_nudge("find", Story.K_FIND, 6.0, 12.0)
		Step.PULL:
			_point_at(room.body("CarRed").global_position + Vector3.UP * 1.6, Story.MARK_PULL)
			if at.x > -31.6 or _tried > 6.0:
				_nudge("pull", Story.K_PULL)
			if has_magnet and not magnet._pulled.is_empty():
				_go(Step.FLING)
		Step.FLING:
			_point_at(Vector3(-19.0, 9.0, 3.0), Story.MARK_THROW)
			if magnet._pulled.is_empty():
				_nudge("pull", Story.K_PULL)
			else:
				_nudge("fling", Story.K_FLING, 6.0, 8.0)
		Step.VISIT:
			_point_at(room.body("Puppy").global_position + Vector3.UP * 2.8, Story.MARK_PSST)
			if int(people[0].told) == 0 and _tried > 1.6 and not _told.has("psst"):
				_told["psst"] = 1
				Sfx.play_at("squeak", room.body("Puppy").global_position, 1.0, 1.3)
				_chat(Story.DOMINO, [Story.DOMINO_PSST], room.body("Puppy"))
			if int(people[0].told) == 0 and _tried > 14.0 and not _talking:
				_listen_to(people[0])  # then he says it a bit louder
			if int(people[0].told) > 0 and (not _talking or _quiet <= 0.0):  # he can listen on the way
				_go(Step.TACKS)
		Step.TACKS:
			_point_at(room.body("TackTin").global_position + Vector3.UP * 2.4, Story.MARK_TACKS)
			if at.distance_to(room.body("TackTin").global_position) < 13.0:
				_nudge("tacks", Story.K_TACKS)
			if has_magnet and magnet._pulled.filter(func(b: VoxelBody) -> bool: return b.has_meta("sharp")).size() >= 3:
				_go(Step.LADDER)
		Step.LADDER:
			var stuck := get_tree().get_nodes_in_group(VoxelBody.GROUP).filter(func(b: VoxelBody) -> bool: return b.has_meta("stuck")).size()
			_point_at(LADDER_AT, Story.MARK_LADDER)
			if stuck < 3:
				_nudge("wall", Story.K_WALL, 6.0, 9.0)
			else:
				_nudge("climb", Story.K_CLIMB, 5.0)
		Step.SHELF:
			_reach(ON_THE_SHELF)
			if _shoe_broken or at.x > 13.0:
				_go(Step.ACROSS)
			elif has_magnet:
				_point_at(room.body("Shoe").global_position + Vector3.UP * 4.6, Story.MARK_BANK)
				_nudge("shoe", Story.K_SHOE, 5.0)
				if _tried > 12.0:
					_go(Step.ACROSS)
		Step.ACROSS:
			_point_at(room.body("Lunchbox").global_position + Vector3.UP * 1.6 + Vector3.LEFT * 2.0, Story.MARK_FLY)
			_nudge("across", Story.K_BIG, 6.0, 9.0)
			if at.y > 19.4 and at.x > 19.4:
				_go(Step.SILL)
		Step.SILL:
			var gap := at.distance_to(KidsRoom.GLASSES[2])
			if in_glass and gap < 5.0:
				_nudge("call", Story.K_CALL, 6.0, 7.0)
			if not in_glass:
				_go(Step.SWAP)
		Step.SWAP:
			_nudge("swap", Story.K_SWAP, 7.0, 6.0)
			if hero.has_seed:
				_reach(HIS_SEED)
				_show_the_plan()
		Step.POPCORN, Step.WARM, Step.POP:
			_make_popcorn(at)
		Step.FIGHT:
			_watch_fight(delta, at)
		Step.TRUCK:
			_watch_truck(at)
	# He found a way of his own? Good for him.
	if step < Step.SHELF and at.y > 18.4 and at.z > 26.0 and at.x < 12.0:
		_go(Step.SHELF)
	elif step < Step.SILL and at.y > 12.4 and at.x > 33.0:
		_go(Step.SILL)


## The door, the truck, the remote. Three pictures say more than a hint.
func _show_the_plan() -> void:
	_go(Step.POPCORN)
	await _film(films.the_plan)
	stage = Stage.PLAY
	_take_over(PI * 0.45, -0.2)


func _make_popcorn(at: Vector3) -> void:
	var k := pocket.inside as PocketKernel
	_pad.visible = k != null and k.hot and not k.is_up()
	if at.y > 23.4 and at.x < -17.0:
		_point_at(REMOTE_UP + Vector3.UP * 2.4, Story.MARK_PUSH)
		if at.distance_to(REMOTE_UP) < 3.5 and hero.is_on_floor():
			_breakfast()
		return
	if k == null:
		if step != Step.POPCORN:
			_go(Step.POPCORN)
		_point_at(KERNELS[0] + Vector3.UP * 1.4, Story.MARK_POPCORN)
		if at.distance_to(KERNELS[0]) < 7.0:
			_nudge("kernel", Story.K_KERNEL, 5.0)
	elif not k.hot:
		if step != Step.WARM:
			_go(Step.WARM)
		if k.meter() > 0.0:  # just stay there
			hud.exit_point = Vector3.INF
			hud.clear_hint()
			return
		_point_at(KidsRoom.BEAM + Vector3.UP * 1.8, Story.MARK_HOT)
		_nudge("warm", Story.K_WARM, 5.0)
	elif k.is_up():
		_point_at(REMOTE_UP + Vector3.UP * 1.6, Story.MARK_WARDROBE)
	else:
		if step != Step.POP:
			_go(Step.POP)
			_told.erase("hot")
			if _talking:  # not now
				_hush()
		var gap := Vector2(at.x - LAUNCH_PAD.x, at.z - LAUNCH_PAD.z).length()
		_point_at(LAUNCH_PAD + Vector3.UP * 2.6, Story.MARK_WAIT)
		if gap > 6.0:
			_nudge("hot", Story.K_HOT, 6.0)
		else:
			_nudge("wait", Story.K_WAIT, 6.0)


## Chalk, on the floor in front of the wardrobe. Only there while something in his belly is ticking.
func _draw_pad() -> void:
	_pad = MeshInstance3D.new()
	var g := VoxelGrid.create(Vector3i(41, 1, 41), VoxelGrid.make_palette({1: Color8(255, 250, 236), 2: Color8(255, 188, 96)}))
	for z in 41:
		for x in 41:
			var r := Vector2(x - 20, z - 20).length()
			var turn := fposmod(atan2(z - 20.0, x - 20.0) / TAU * 14.0, 1.0)
			if r > 17.4 and r < 20.2 and turn < 0.72 and randf() < 0.93:
				g.cells[g.index(x, 0, z)] = 1
			elif r > 5.0 and r < 7.4 and randf() < 0.9:
				g.cells[g.index(x, 0, z)] = 2
	_pad.mesh = VoxelMesher.whole_mesh(g, 0.11, Vector3(-20.5, 0, -20.5) * 0.11)
	_pad.material_override = VoxelBody.MATERIAL
	_pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pad.position = LAUNCH_PAD + Vector3.UP * 0.01
	_pad.visible = false
	add_child(_pad)


## It was only ever meant for a doll's stove.
func _found_the_magnet() -> void:
	_go(Step.PULL)
	hero.model.squash(-0.35)
	Sfx.play("power", 0.7, 1.1)
	Debris.puff(hero.global_position + Vector3.UP, Color("f04438"), 14, 0.07, 3.5)
	hud.clear_hint()
	hud.name_card(Story.MAGNET, Story.MAGNET_LINE, 2.4, 0.24)


## One good hit is enough. This is supposed to be fun, not physics homework.
func _topple(speed: float) -> void:
	if _fell or _tipping or speed < 8.0 or stage != Stage.PLAY:
		return
	_tipping = true
	var way := (Vector3(-19.0, 0, 3.0) - hero.global_position) * Vector3(1, 0, 1)
	way = way.normalized()
	var i := 0
	for b: Variant in _tower:
		if is_instance_valid(b) and not (b as VoxelBody).freeze:
			(b as VoxelBody).sleeping = false
			(b as VoxelBody).linear_velocity += way * 1.6 * i + Vector3(randf_range(-0.4, 0.4), 0.3 * i, randf_range(-0.4, 0.4))
			(b as VoxelBody).angular_velocity += Vector3.UP.cross(way) * 0.35 * i
		i += 1
	await get_tree().create_timer(2.5, false).timeout
	_tipping = false


## Is the tower still standing?
func _watch_tower() -> void:
	if _fell:
		return
	var moved := 0
	for b: Variant in _tower:
		if not is_instance_valid(b) or (b as Node3D).global_position.distance_to(_tower[b]) > 1.6:
			moved += 1
	if moved >= 3:
		_fell = true
		Sfx.play_at("crash", Vector3(-19, 2, 3), 0.7)
		eye.shake(0.4)
		_wake_robots()
		hide_sticker("toy", Vector3(-19.0, 1.4, 3.0))
		if step <= Step.FLING:
			_go(Step.VISIT)


# --- every frame --------------------------------------------------------------------------------

func _process(delta: float) -> void:
	super(delta)
	if stage != Stage.PLAY:
		hud.tags = []
		hud.warm = -1.0
		hud.fuse = -1.0
		hud.aimed = ""
		_pad.visible = false
		return
	if stash != null and stash.active:
		hud.exit_point = Vector3.INF
		_show_pocket()
		return
	if cheek != null and cheek.visible:
		hud.exit_point = Vector3.INF
		hud.tags = []
		if hero.has_seed:
			_point_at(Cheek.AT + Cheek.GOAL, "%d / %d" % [cheek.goals, Cheek.GOALS])
			_nudge("football", Story.K_KICK, 5.0, 9.0)
		_tried += delta
		return
	_watch_tower()
	_follow_steps(delta)
	_meet_people(delta)
	_show_pocket()
	_hot_radiator(delta)
	var called := Input.is_action_pressed("call") and not _calling
	_calling = Input.is_action_pressed("call")
	if in_glass and called:
		if hero.global_position.distance_to(KidsRoom.GLASSES[2]) < 5.0:
			_free_the_seed()
		else:
			_tell("stuck", Story.K_STUCK, 3.0, 2)
			Sfx.play_at("clink", _socket.global_position, 1.0, 1.3)
			var t := create_tween()
			for k in 4:
				t.tween_property(_socket, "rotation:z", 0.35 * (1 if k % 2 else -1), 0.07)
			t.tween_property(_socket, "rotation:z", 0.0, 0.07)


func _show_pocket() -> void:
	hud.tags = []
	hud.warm = -1.0
	hud.fuse = -1.0
	var next := pocket.nearest
	if is_instance_valid(next):
		var what: String = Story.MARK_SEED if next is Seed else Story.THINGS.get((next as PocketItem).title, (next as PocketItem).title)
		hud.tags.append([next.global_position + Vector3.UP * 0.9, "{swap} " + tr(what), true])
	var k := pocket.inside as PocketKernel
	if k and not k.is_up():
		hud.warm = k.meter()
		hud.fuse = k.seconds_left() if k.hot else -1.0
	hud.aimed = ""
	if step >= Step.ACROSS and pocket.inside == magnet and magnet._flying_to == Vector3.INF and magnet._wall == Vector3.ZERO:
		var there := magnet.could_fly_to()
		if there != Vector3.INF and there.distance_to(hero.global_position) > 3.0:
			hud.aimed = Story.K_FLY


## It is autumn, and somebody forgot to turn the heating down.
func _hot_radiator(delta: float) -> void:
	_burnt -= delta
	var at := hero.global_position
	if _burnt > 0.0 or at.y > 10.4 or not HEATING.has_point(Vector2(at.x, at.z)):
		return
	_burnt = 0.8
	hero.velocity = Vector3(-9.0, 8.0, 0.0)
	hero.model.set_mood(HeroModel.Mood.HURT, 0.6)
	hero._change_freshness(-4.0, Vector3.RIGHT)
	magnet._leave_wall(0.8)
	Sfx.play_at("sizzle", at, 1.0, 0.8)
	Sfx.play("hurt", 0.6)
	Debris.puff(at + Vector3.UP * 0.8, Color("f4efe6"), 12, 0.09, 2.0, Vector3.UP * 3)
	_tell("radiator", Story.K_RADIATOR, 3.0, 2)
