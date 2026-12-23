class_name GlueRoom
extends TestRoom
## Chapter 5, the other half of it: he can build with himself.

const KEYS: Array[String] = ["Hold {use} Spit glue", "Walk and climb on it", "It holds loose things", "Get the 3 limes"]
const LIMES: Array[Vector3] = [Vector3(-37.6, 11.0, 14.5), Vector3(0.0, 12.0, -13.5), Vector3(14.5, 20.6, 0.0)]

var glue: Glue
var got := 0
var clock_on := false
var took := 0.0


func _build() -> void:
	start = Vector3(-18.0, 0.05, 12.0)
	start_yaw = PI * 0.5 + 0.12
	start_pitch = -0.10
	clear_away(["CrispsC", "Slippers", "Yarn", "CakeDome", "MugTable", "Cookbook"])
	for at in LIMES:
		var p := Pickup.put(self, hero, "lime_slice", at, 0.10)
		p.process_mode = Node.PROCESS_MODE_PAUSABLE
		p.taken.connect(_took_one)
	# The one in the middle of the room hangs on a string.
	var line := MeshInstance3D.new()
	var rod := BoxMesh.new()
	rod.size = Vector3(0.06, 28.0 - LIMES[1].y - 0.8, 0.06)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("f4ead0")
	rod.material = mat
	line.mesh = rod
	line.position = LIMES[1] + Vector3.UP * (rod.size.y * 0.5 + 0.8)
	add_child(line)


func _begin() -> void:
	hero.has_seed = false
	hero.model.has_seed = false
	seed_body.hold()
	hero.can.call = false
	hud.seed_matters = false
	glue = Glue.new()
	glue.give(hero)
	board.keys = KEYS


func _took_one() -> void:
	got += 1
	if got < LIMES.size():
		board.shout("%d / %d" % [got, LIMES.size()], 1.2)
		return
	clock_on = false
	Sfx.play("ding", 1.0)
	board.shout("All of them! %d blobs" % glue.used, 5.0)


func _process(delta: float) -> void:
	super(delta)
	if glue == null:
		return
	heals = 0.0 if Input.is_action_pressed("use") else 14.0
	if glue.used > 0 and got < LIMES.size():
		clock_on = true
	if clock_on and not get_tree().paused:
		took += delta
	board.numbers = [["limes", "%d / %d" % [got, LIMES.size()]], ["blobs used", str(glue.used)], ["time", Ui.clock(took)]]
	board.tags = []
	for l: Node3D in get_tree().get_nodes_in_group("rooms_limes"):
		board.tags.append([l.global_position + Vector3.UP, "lime", true])
