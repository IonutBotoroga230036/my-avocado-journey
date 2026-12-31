class_name Man
extends Mom
## The kid, many years later. The head has stopped growing at some point, and the rest has caught up.

const FACE := ["eye", "pupil", "lid", "brow", "mouth_smile", "mouth_flat", "mouth_open", "mouth_hum", "hand_flat", "hand_hold", "hand_fist"]


func _init() -> void:
	outfit = "man"


func _file(what: String) -> String:
	if what == "head":
		return "res://assets/man/head.vox"
	return "res://assets/kid/%s.vox" % what if what in FACE else super(what)


func _ready() -> void:
	size = 1.04
	scale = Vector3.ONE * size
	super()
	_mess.visible = false
	head.scale = Vector3.ONE * 1.02
	(_waist.get_child(0) as Node3D).scale = Vector3(1.10, 1.0, 1.02)
	for p in _pupils:
		p.position.x -= 0.5 * HEAD
