class_name GlueBlob
extends StaticBody3D
## One spoonful of guacamole. It holds things together until it is brown.

const V := 0.12
const SIZE := Vector3(1.12, 0.78, 1.12)
const LIFE := 16.0
const OLD := 5.0  ## for so many seconds before the end it is brown and trembles

var mesh: Mesh

var _age := 0.0
var _view: MeshInstance3D
var _held: Array[VoxelBody] = []
var _life := LIFE


func _ready() -> void:
	collision_layer = VoxelBody.LAYER_PROPS
	collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = SIZE
	add_child(shape)
	_view = MeshInstance3D.new()
	_view.mesh = mesh
	_view.material_override = VoxelBody.PROP_MATERIAL
	_view.rotation.y = randi() % 4 * PI * 0.5
	_view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_view)
	_view.scale = Vector3.ONE * 0.3
	create_tween().tween_property(_view, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_life = LIFE * randf_range(0.92, 1.12)
	Sfx.play_at("splat", global_position, 0.35, randf_range(1.2, 1.6))


## Everything loose that it touches stays where it is.
func stick_to(what: Object) -> void:
	var touched: Array[VoxelBody] = []
	for b in VoxelBody.loose_ones():
		if b == what or b.near(global_position, 0.75):
			touched.append(b)
	for b in touched:
		if b.has_meta("stuck"):
			continue
		b.set_meta("glued", int(b.get_meta("glued", 0)) + 1)
		b.freeze = true
		_held.append(b)


func _process(delta: float) -> void:
	_age += delta
	var brown := smoothstep(_life - OLD - 3.0, _life - 1.0, _age)
	_view.set_instance_shader_parameter("tint", Color.WHITE.lerp(Color(0.46, 0.30, 0.18), brown))
	if _age > _life - 1.6:
		_view.position = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.03
	if _age > _life:
		crumble()


func crumble() -> void:
	if is_queued_for_deletion():
		return
	for b: Variant in _held:
		if is_instance_valid(b):
			var body: VoxelBody = b
			var left := int(body.get_meta("glued", 1)) - 1
			body.set_meta("glued", left)
			if left <= 0:
				body.freeze = false
				body.sleeping = false
	Debris.puff(global_position, Color("6b4a2c"), 7, 0.13, 2.2)
	Sfx.play_at("splat", global_position, 0.25, 0.7)
	queue_free()
