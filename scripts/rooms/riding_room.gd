class_name RidingRoom
extends TestRoom
## Chapter 5 in small: the cat is a horse, and the crow has the seed.

const KEYS: Array[String] = ["{move} Swing the string, the cat follows", "{use} Flick it, the cat jumps there", "Catch the crow 5 times"]

var ride: CatRide
var crow: Crow
var clock_on := false
var took := 0.0
var got_it := false


func _build() -> void:
	tune = "music_cat"
	start = Vector3(-20.0, 0.05, 2.0)
	start_yaw = -PI * 0.5
	start_pitch = -0.20
	clear_away(["CatBed", "Slippers", "CrispsA", "CrispsB", "CrispsC", "ToyMouse"])
	crow = Crow.new()
	add_child(crow)
	crow.spots = [Vector3(-3.0, 0.0, 1.0), Vector3(14.5, 9.0, 0.0), Vector3(-20.6, 10.8, -26.6), Vector3(1.2, 10.8, -26.6), Vector3(35.6, 6.0, -8.0), Vector3(-34.6, 14.2, -7.4),
		Vector3(28.6, 10.8, -26.6), Vector3(-29.2, 9.6, 27.2), Vector3(28.2, 8.0, -20.4), Vector3(-8.4, 3.6, -20.2), Vector3(4.0, 0.0, 20.0)]
	for i in crow.spots.size():  # right on top of whatever is there
		var at: Vector3 = crow.spots[i]
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 6.0, at + Vector3.DOWN * 20.0, 0b11)
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if hit:
			crow.spots[i] = hit.position


func _begin() -> void:
	seed_body.visible = true
	seed_body.steal(crow.claws)
	hero.has_seed = false
	hero.model.has_seed = false
	hero.can.call = false
	ride = CatRide.new()
	ride.give(hero)
	ride.mount(start, start_yaw)
	ride.prey = crow
	crow.afraid_of = ride.cat
	crow.start(0)
	_take_over(start_yaw, start_pitch)
	board.keys = KEYS
	crow.caught.connect(func(times: int) -> void:
		hit_stop(0.10)
		get_tree().call_group("camera_shaker", "shake", 0.5)
		if times < crow.enough:
			board.shout("%d / %d" % [times, crow.enough], 1.2))
	crow.gave_up.connect(_it_let_go)


func _it_let_go() -> void:
	clock_on = false
	got_it = true
	hero._catch_seed()
	hero.model.set_mood(HeroModel.Mood.HAPPY)
	var old := best("riding")
	var is_new := old <= 0.0 or took < old
	if is_new:
		var all: Dictionary = (Save.read("game", "records") as Dictionary).duplicate()
		all["riding"] = took
		Save.write("game", "records", all)
	Sfx.play("ding", 1.0)
	board.shout(("New record: " if is_new else "Got it! ") + Ui.clock(took), 5.0)


func _physics_process(delta: float) -> void:
	if ride == null or crow == null or not is_instance_valid(ride.cat) or get_tree().paused:
		return
	ride.prey_speed = crow.velocity
	if ride.speed > 2.0 and not got_it:
		clock_on = true
	if clock_on:
		took += delta
	if ride.state == CatRide.State.JUMP and crow.can_be_hit():
		var paws := ride.cat.global_position + ride.forward() * 1.6 + Vector3.UP * 2.0
		if Geometry3D.get_closest_point_to_segment(crow.global_position, ride.cat.global_position + Vector3.UP * 1.5, paws + ride.forward() * 1.6).distance_to(crow.global_position) < 2.8:
			crow.hit(ride.cat.velocity)


func _process(delta: float) -> void:
	super(delta)
	if crow == null or ride == null:
		return
	board.numbers = [["crow", "%d / %d" % [crow.hits, crow.enough]], ["time", Ui.clock(took)]]
	if best("riding") > 0.0:
		board.numbers.append(["your best", Ui.clock(best("riding"))])
