class_name HeroPose
extends SkeletonModifier3D
## Adds arm poses on top of the hand-made Idle / Walking / Running animations.

var panic := 0.0  ## arms in the air, flailing
var carry := 0.0  ## both arms up, holding the seed overhead
var shoot := 0.0  ## one arm forward, holding the bow
var tuck := 0.0  ## arms and legs pulled in, for the ground pound
var point: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]  ## where an arm points, as he sees it: -z is in front of him. The longer, the more
var arms := Vector2.ONE  ## how far each arm has grown, left and right
var legs := 1.0

var _time := 0.0
var _grown := true
var _upper := PackedInt32Array()
var _lower := PackedInt32Array()
var _thigh := PackedInt32Array()
var _shin := PackedInt32Array()


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if _upper.is_empty():
		_upper = [sk.find_bone("UpperArm.L"), sk.find_bone("UpperArm.R")]
		_lower = [sk.find_bone("LowerArm.L"), sk.find_bone("LowerArm.R")]
		_thigh = [sk.find_bone("UpperLeg.L"), sk.find_bone("UpperLeg.R")]
		_shin = [sk.find_bone("LowerLeg.L"), sk.find_bone("LowerLeg.R")]
	_time += delta
	for s in 2:
		var side := 1.0 if s == 0 else -1.0
		if panic > 0.01:
			var wave := sin(_time * 19.0 + s * 2.1)
			_raise(sk, s, side * deg_to_rad(66.0 + wave * 20.0), -0.35 * side * wave, panic)
		if carry > 0.01:
			_raise(sk, s, side * deg_to_rad(108.0), 0.25 * side, carry)
		if shoot > 0.01 and s == 0:
			var arm := sk.get_bone_global_pose(_upper[s])
			var rest := sk.get_bone_global_rest(_upper[s]).basis.orthonormalized()
			arm.basis = arm.basis.orthonormalized().slerp(Basis(Vector3.UP, -PI * 0.5) * rest, shoot)
			sk.set_bone_global_pose(_upper[s], arm)
		if point[s] != Vector3.ZERO:
			_point(sk, s, Vector3(-point[s].x, point[s].y, -point[s].z))
		if tuck > 0.01:
			_raise(sk, s, side * deg_to_rad(20.0), 0.9 * side, tuck)
			_bend(sk, _thigh[s], -1.5, tuck)
			_bend(sk, _shin[s], 1.9, tuck)
	if _grown and arms == Vector2.ONE and legs == 1.0:
		return
	_grown = arms == Vector2.ONE and legs == 1.0
	for s in 2:
		sk.set_bone_pose_scale(_upper[s], Vector3.ONE * maxf(arms[s], 0.002))
		sk.set_bone_pose_scale(_thigh[s], Vector3.ONE * maxf(legs, 0.002))


## Points an arm up from its rest pose (straight out to the side).
func _raise(sk: Skeleton3D, s: int, angle: float, elbow: float, weight: float) -> void:
	var pose := sk.get_bone_global_pose(_upper[s])
	var rest := sk.get_bone_global_rest(_upper[s]).basis.orthonormalized()
	pose.basis = pose.basis.orthonormalized().slerp(Basis(Vector3.BACK, angle) * rest, weight)
	sk.set_bone_global_pose(_upper[s], pose)
	var lower := sk.get_bone_rest(_lower[s]).basis.get_rotation_quaternion()
	var straight := sk.get_bone_pose_rotation(_lower[s]).slerp(lower, weight)
	sk.set_bone_pose_rotation(_lower[s], straight)
	var low := sk.get_bone_global_pose(_lower[s])
	low.basis = Basis(Vector3.BACK, elbow * weight) * low.basis
	sk.set_bone_global_pose(_lower[s], low)


## A straight arm. Bones point along their own y.
func _point(sk: Skeleton3D, s: int, way: Vector3) -> void:
	var weight := minf(way.length(), 1.0)
	var arm := sk.get_bone_global_pose(_upper[s])
	var now := arm.basis.y.normalized()
	var turn := Quaternion.IDENTITY.slerp(Quaternion(now, way.normalized()), weight)
	arm.basis = Basis(turn) * arm.basis
	sk.set_bone_global_pose(_upper[s], arm)
	var straight := sk.get_bone_rest(_lower[s]).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(_lower[s], sk.get_bone_pose_rotation(_lower[s]).slerp(straight, weight))


func _bend(sk: Skeleton3D, bone: int, angle: float, weight: float) -> void:
	var pose := sk.get_bone_global_pose(bone)
	pose.basis = Basis(Vector3.RIGHT, angle * weight) * pose.basis
	sk.set_bone_global_pose(bone, pose)
