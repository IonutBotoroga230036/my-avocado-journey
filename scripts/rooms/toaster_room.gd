class_name ToasterRoom
extends TestRoom
## How chapter 3 ends: the toaster shoots both halves out of the kitchen. In here it is for sport.

const INSIDE: Array[String] = ["{look} Aim", "Hold {use} Lever down, let go"]
const FLYING: Array[String] = ["{move} Steer", "{use} Dive"]
const OUT: Array[String] = ["{call} Back into the toaster"]
const PLACE := Vector3(19.6, 9.0, 0.0)
## Where the targets are, and which way they look.
const TARGETS := [[Vector3(-3.0, 13.0, -3.0), 0.0], [Vector3(-14.0, 8.0, 14.0), -0.4], [Vector3(-32.0, 17.0, -4.0), 0.0], [Vector3(-8.0, 19.0, -20.0), 0.7], [Vector3(-27.0, 5.0, 23.0), -0.4]]

var toaster: Toaster
var hits := 0
var tries := 0
var last := 0.0
var _left: Array[VoxelBody] = []


func _build() -> void:
	start = PLACE + Vector3(0, 0.1, 3.0)
	start_yaw = PI * 0.5
	clear_away(["Toaster", "CerealTable", "MilkTable", "PlatesTable", "FruitBowl", "CakeDome", "MugTable", "Cookbook", "VaseTable", "Lamp"])
	for t: Array in TARGETS:
		var b := kitchen.make("toys/target", t[0], 0.13, VoxelBody.Anchor.BACK, "wood", PI * 0.5 + t[1])
		b.damaged.connect(_hit.bind(b))
		_left.append(b)
		# Hangs on a string from the ceiling.
		var line := MeshInstance3D.new()
		var rod := BoxMesh.new()
		var high := 28.0 - (t[0] as Vector3).y - 2.2
		rod.size = Vector3(0.06, high, 0.06)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("f4ead0")
		rod.material = mat
		line.mesh = rod
		line.position = (t[0] as Vector3) + Vector3.UP * (high * 0.5 + 2.2)
		add_child(line)
	await kitchen.finish_building()


func _begin() -> void:
	toaster = Toaster.new()
	toaster.give(hero)
	toaster.place(PLACE, start_yaw)
	toaster.climb_in()
	board.keys = INSIDE
	toaster.launched.connect(func() -> void:
		tries += 1
		board.keys = FLYING)
	toaster.stopped.connect(func(far: float) -> void:
		last = far
		board.keys = OUT
		if record("toaster", far):
			board.shout("%.1f avocados! New record" % far, 2.4)
		else:
			board.shout("%.1f avocados" % far, 1.6))


func _hit(_b: VoxelBody, _lost: int, which: VoxelBody) -> void:
	if not _left.has(which):
		return
	_left.erase(which)
	hits += 1
	Sfx.play("ding", 1.0, 0.9 + hits * 0.1)
	board.shout("%d / %d" % [hits, TARGETS.size()] if hits < TARGETS.size() else "All five, in %d flights!" % tries, 1.4 if hits < TARGETS.size() else 5.0)


func _physics_process(_delta: float) -> void:
	if toaster and not get_tree().paused and toaster.state == Toaster.State.OUT and hero.controllable and Input.is_action_just_pressed("call"):
		toaster.climb_in()
		board.keys = INSIDE


func _process(delta: float) -> void:
	super(delta)
	if toaster == null:
		return
	board.bar = toaster.charge if toaster.charge >= 0.0 else -1.0
	board.bar_name = "how far"
	board.numbers = [["targets", "%d / %d" % [hits, TARGETS.size()]], ["flights", str(tries)], ["avocados far", "%.1f" % (toaster.far if toaster.state == Toaster.State.FLYING else last)], ["your best", "%.1f" % best("toaster")]]
