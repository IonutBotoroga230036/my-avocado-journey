class_name RollingRoom
extends TestRoom
## Chapter 4 in small: two halves make a ball. How much can it break in a minute?

const MINUTE := 60.0
const APART: Array[String] = ["{swap} Hug", "Hold {use} Throw the seed to the other half", "{call} Get it back"]
const ROLL: Array[String] = ["{move} Roll", "{dash} Faster", "{jump} Hop", "In the air {slam} Cannonball", "{swap} Let go"]

var hug: Hug
var clock_left := MINUTE
var running := false
var before := 0
var broken := 0
var done := false


func _build() -> void:
	tune = "music_cat"
	start = Vector3(25.0, 0.05, 18.0)
	start_yaw = PI * 0.5
	start_pitch = -0.16
	clear_away(["CrispBag", "CrispsA", "CrispsB", "CrispsC", "ToyMouse", "Slippers", "ToyCar", "BlockA", "BlockV", "BlockO", "BlockD", "BlockC", "Yarn", "BagA", "Laundry", "BoxOpen"])
	# Skittles. They know what is coming.
	for row in 4:
		for i in row + 1:
			kitchen.make("toys/pin", Vector3(6.0 - row * 2.1, 0.0, 18.0 + (i - row * 0.5) * 2.3), 0.10, VoxelBody.Anchor.LOOSE, "wood", PI * 0.5)
	# His name, sort of, as high as the counter.
	var letters := ["o", "d", "a", "c", "o", "v", "a"]
	for i in letters.size():
		var yaw := 0.06 * sin(i * 2.4)
		kitchen.make("fine/block_%s" % letters[i], Vector3(-13.0, i * 2.11, 14.0), 0.15, VoxelBody.Anchor.LOOSE, "wood", PI * 0.5 + yaw)
	# A ramp, and something to land in.
	ramp(Vector3(-3.0, 0.0, 5.0), PI * 0.5, 0.30)
	for i in 6:
		var level_ := 0 if i < 3 else (1 if i < 5 else 2)
		var n := i if i < 3 else (i - 3 if i < 5 else 0)
		kitchen.make("fine/box_mid", Vector3(-24.0, level_ * 3.95, 5.0 + (n - (2 - level_) * 0.5) * 5.1), 0.15, VoxelBody.Anchor.LOOSE, "paper", PI * 0.5)
	# Everything Mom has been saving.
	for i in 9:
		var what: Array = [["fine/jar_jam", "glass"], ["fine/jar_pickle", "glass"], ["fine/vase", "glass"], ["fine/milk", "paper"], ["fine/can_blue", "metal"]][i % 5]
		kitchen.make(what[0], Vector3(-22.0 + (i % 3) * 0.6, 0.0, 14.0 + i * 1.35), 0.13, VoxelBody.Anchor.LOOSE, what[1], i * 0.7)
	for i in 10:
		var level_ := 0 if i < 4 else (1 if i < 7 else (2 if i < 9 else 3))
		var n := i if i < 4 else (i - 4 if i < 7 else (i - 7 if i < 9 else 0))
		kitchen.make(["fine/can_red", "fine/can_green", "fine/can_blue"][i % 3], Vector3(4.0 + (n - (3 - level_) * 0.5) * 2.05, level_ * 2.17, 26.0), 0.12, VoxelBody.Anchor.LOOSE, "metal", i)
	await kitchen.finish_building()


## A piece of race track that goes up.
func ramp(foot: Vector3, yaw: float, slope: float) -> void:
	var b := kitchen.make("toys/track", foot, 0.15, VoxelBody.Anchor.FLOOR, "wood")
	b.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, slope), foot + Basis(Vector3.UP, yaw) * Vector3(0, sin(slope) * 6.0, 0))
	b.toughness = 3.0


func _begin() -> void:
	hug = Hug.new()
	hug.give(hero)
	board.keys = APART
	hug.changed.connect(func(together: bool) -> void:
		board.keys = ROLL if together else APART
		if together and not running and not done:
			running = true
			before = VoxelBody.destroyed_total
			board.shout("60 seconds. Go!", 1.5))


func _process(delta: float) -> void:
	super(delta)
	if hug == null:
		return
	board.tags = []
	if not hug.together() and hug.other.visible:
		board.tags.append([hug.other.global_position + Vector3.UP * 2.3, "{swap} Hug", hug.other.global_position.distance_to(hero.global_position) < 9.0])
	if running and not get_tree().paused:
		clock_left -= delta
		broken = VoxelBody.destroyed_total - before
		if clock_left <= 0.0:
			running = false
			done = true
			clock_left = 0.0
			Sfx.play("ding", 1.0)
			var is_new := record("rolling", broken)
			board.shout("%s%s voxels" % ["New record: " if is_new else "", with_spaces(broken)], 5.0)
	board.numbers = [["voxels broken", with_spaces(broken)], ["seconds left", str(ceili(clock_left))]]
	if best("rolling") > 0.0:
		board.numbers.append(["your best", with_spaces(int(best("rolling")))])


## 12430 is 12 430.
static func with_spaces(n: int) -> String:
	var t := str(n)
	for i in range(t.length() - 3, 0, -3):
		t = t.insert(i, " ")
	return t
