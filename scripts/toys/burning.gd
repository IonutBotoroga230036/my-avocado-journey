class_name Burning
extends Node
## Fire that eats its way through a piece of furniture, upwards if it can. Wood, paper and plants
## burn, everything else does not.

const BITE := 0.42

var body: VoxelBody
var fire: Flames
var left := 16  ## bites

var _spot := Vector3.ZERO  ## where it burns, seen from the body
var _wait := 0.0


static func light(b: VoxelBody, at: Vector3, flames: Flames) -> void:
	if not b.kind in ["wood", "paper", "plant"] or b.anchor == VoxelBody.Anchor.ROOM or b.has_node("Burning") or b.is_queued_for_deletion():
		return
	var f := Burning.new()
	f.name = "Burning"
	f.body = b
	f.fire = flames
	f.left = {"paper": 26, "plant": 22}.get(b.kind, 15)
	# The nearest point of it that is still there.
	var size := Vector3(b._dims) * b.voxel
	var p := b.global_transform.affine_inverse() * at
	f._spot = p.clamp(b.origin + Vector3.ONE * 0.1, b.origin + size - Vector3.ONE * 0.1)
	b.add_child(f)


func _process(delta: float) -> void:
	if not is_instance_valid(fire) or body.is_queued_for_deletion():
		queue_free()
		return
	_wait -= delta
	var at := body.global_transform * _spot
	if randf() < delta * 26.0:
		fire.puff(at, 2, 0.20, Vector3.UP * 1.5, 0.9, 1.2)
	if _wait > 0.0:
		return
	_wait = randf_range(0.09, 0.17)
	left -= 1
	body.carve(at, BITE, Vector3.UP * 1.5, 4)
	if left % 5 == 0:
		Sfx.play_at("fire", at, 0.35, randf_range(1.2, 1.5))
	if left <= 0 or body.is_queued_for_deletion():
		queue_free()
		return
	for i in 14:
		var next := _spot + Vector3(randf_range(-1, 1), randf_range(-0.45, 1.0), randf_range(-1, 1)).normalized() * (BITE * randf_range(0.8, 1.5) + i * 0.05)
		if not body.is_empty_at(body.global_transform * next):
			_spot = next
			return
	left = 0
