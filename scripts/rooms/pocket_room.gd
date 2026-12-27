class_name PocketRoom
extends TestRoom
## Chapter 3 in small: four things that fit in the hole where the seed was.

const NOTHING: Array[String] = ["{swap} Put something in your belly"]

var pocket: Pocket


func _build() -> void:
	start = Vector3(-14.0, 0.05, 1.0)
	start_yaw = 0.28
	clear_away(["Slippers", "Laundry", "CrispsA", "CrispsB", "CrispBag"])
	var spot := start + Vector3(0, 0, -5.0)
	var i := 0
	for item: PocketItem in [PocketMagnet.new(), PocketChili.new(), PocketKernel.new(), PocketIce.new()]:
		var at := spot + Vector3(-6.0 + i * 4.0 - 1.5, 0.0, -absf(i - 1.5) * -0.8)
		var plate := kitchen.make("fine/plates", at, 0.05, VoxelBody.Anchor.FLOOR, "glass")
		plate.name = "Plate%d" % i
		item.position = at + Vector3.UP * 1.6
		add_child(item)
		i += 1
	# Cutlery for the magnet: some on the floor, some on the counter.
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for k in 16:
		var what: String = ["toys/fork", "toys/spoon", "toys/table_knife"][k % 3]
		var at := Vector3(-24.0 + rng.randf_range(-3.5, 3.5), 0.3 + k * 0.05, -11.0 + rng.randf_range(-3.0, 3.0)) if k < 10 else Vector3(-20.0 + k * 0.7 - 6.0, 11.2, -25.4 + rng.randf_range(-0.6, 0.6))
		var b := kitchen.make(what, at, 0.078, VoxelBody.Anchor.LOOSE, "metal", rng.randf() * TAU)
		b.set_meta("sharp", true)
	await kitchen.finish_building()


func _begin() -> void:
	pocket = Pocket.new()
	pocket.give(hero)
	pocket.changed.connect(func(what: PocketItem) -> void:
		board.keys = NOTHING if what == null else ([what.title] as Array[String]) + what.keys)
	board.keys = NOTHING


func _process(delta: float) -> void:
	super(delta)
	board.tags = []
	if pocket == null or hero == null:
		return
	board.bar = pocket.inside.meter() if pocket.inside else -1.0
	board.bar_name = pocket.inside.meter_name() if pocket.inside else ""
	for item: PocketItem in get_tree().get_nodes_in_group(PocketItem.GROUP):
		if item.is_there() and item.global_position.distance_to(hero.global_position) < 24.0:
			var here := item == pocket.nearest
			board.tags.append([item.global_position + Vector3.UP * 1.1, ("{swap} " if here else "") + item.title, here])
	if pocket.nearest is Seed:
		board.tags.append([seed_body.global_position + Vector3.UP * 0.9, "{swap} Seed", true])
