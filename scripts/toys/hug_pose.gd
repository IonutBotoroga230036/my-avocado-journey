class_name HugPose
extends SkeletonModifier3D
## Both arms forward, around whoever is standing in front of him. Legs pulled in a little.

var fold := 0.75  ## how far the hands reach around
var brotherly := false  ## one arm over the shoulder, the other one below, like two who have known each other forever
var pat := 0.0  ## and the lower hand claps him on the back: 1 is as far away from it as it gets

var _upper := PackedInt32Array()
var _lower := PackedInt32Array()
var _thigh := PackedInt32Array()


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if _upper.is_empty():
		_upper = [sk.find_bone("UpperArm.L"), sk.find_bone("UpperArm.R")]
		_lower = [sk.find_bone("LowerArm.L"), sk.find_bone("LowerArm.R")]
		_thigh = [sk.find_bone("UpperLeg.L"), sk.find_bone("UpperLeg.R")]
	for s in 2:
		var side := 1.0 if s == 0 else -1.0
		sk.set_bone_pose_scale(_thigh[s], Vector3.ONE * 0.75)
		if brotherly:
			sk.set_bone_pose_rotation(_lower[s], sk.get_bone_rest(_lower[s]).basis.get_rotation_quaternion())
			if s == 0:
				_aim(sk, _upper[s], Vector3(side * 0.16, 0.30, 0.90))
				_aim(sk, _lower[s], Vector3(-side * 0.62, -0.62, 0.34))
			else:
				_aim(sk, _upper[s], Vector3(side * 0.30, -0.42, 0.86))
				_aim(sk, _lower[s], Vector3(-side * lerpf(0.90, 0.25, pat), 0.10, lerpf(0.30, 0.95, pat)))
			continue
		var arm := sk.get_bone_global_pose(_upper[s])
		var rest := sk.get_bone_global_rest(_upper[s]).basis.orthonormalized()
		arm.basis = Basis(Vector3.RIGHT, -0.30) * Basis(Vector3.UP, -side * (PI * 0.5 + 0.06)) * rest
		sk.set_bone_global_pose(_upper[s], arm)
		sk.set_bone_pose_rotation(_lower[s], sk.get_bone_rest(_lower[s]).basis.get_rotation_quaternion())
		var low := sk.get_bone_global_pose(_lower[s])
		low.basis = Basis(Vector3.UP, -side * fold) * low.basis
		sk.set_bone_global_pose(_lower[s], low)


## Bones point along their own y. +z is in front of him.
func _aim(sk: Skeleton3D, bone: int, way: Vector3) -> void:
	var now := sk.get_bone_global_pose(bone)
	now.basis = Basis(Quaternion(now.basis.y.normalized(), way.normalized())) * now.basis
	sk.set_bone_global_pose(bone, now)
