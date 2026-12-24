class_name Kid
extends Mom
## Seven years old. Not evil, just seven. Moves like Mom (see mom.gd), only everything is smaller,
## apart from the head.
##
## Nobody in this game ever says the name.

const OWN := ["head", "mess", "hand_flat", "hand_hold", "hand_fist", "eye", "pupil", "lid", "brow", "mouth_smile", "mouth_flat", "mouth_open", "mouth_hum"]
const SMALL := 0.62


func _init() -> void:
	outfit = "school"


func _file(what: String) -> String:
	return "res://assets/kid/%s.vox" % what if what in OWN else super(what)


func _ready() -> void:
	size = SMALL
	scale = Vector3.ONE * size
	shoulders = 1.95
	super()
	_mess.visible = false
	head.scale = Vector3.ONE * 1.72
	(_waist.get_child(0) as Node3D).scale = Vector3(0.84, 1.0, 0.90)
	for bone: Node3D in _uppers + _lowers + _thighs + _shins:  # thin arms, thin legs
		(bone.get_child(0) as Node3D).scale = Vector3(0.84, 1.0, 0.84)
	for p in _pupils:
		p.position.x -= 0.5 * HEAD
