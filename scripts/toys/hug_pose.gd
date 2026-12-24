class_name HugPose
extends SkeletonModifier3D
## Both arms forward, around whoever is standing in front of him. Legs pulled in a little.

var fold := 0.75  ## how far the hands reach around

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
		var arm := sk.get_bone_global_pose(_upper[s])
		var rest := sk.get_bone_global_rest(_upper[s]).basis.orthonormalized()
		arm.basis = Basis(Vector3.RIGHT, -0.30) * Basis(Vector3.UP, -side * (PI * 0.5 + 0.06)) * rest
		sk.set_bone_global_pose(_upper[s], arm)
		sk.set_bone_pose_rotation(_lower[s], sk.get_bone_rest(_lower[s]).basis.get_rotation_quaternion())
		var low := sk.get_bone_global_pose(_lower[s])
		low.basis = Basis(Vector3.UP, -side * fold) * low.basis
		sk.set_bone_global_pose(_lower[s], low)
		sk.set_bone_pose_scale(_thigh[s], Vector3.ONE * 0.75)
