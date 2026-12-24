class_name Mirror
extends MeshInstance3D
## A real one. A second camera stands behind the wall, where the mirror image of the first one would
## be, and what it sees is shown on the glass.

const HALF := 0.75  ## nobody counts the pixels in a bathroom mirror

var on := false  ## it costs as much as a second game, so only when somebody looks

var _stage: SubViewport
var _eye: Camera3D
var _glass: ShaderMaterial


## `size` is the glass. The mirror looks along its own +z.
func _init(size: Vector2 = Vector2.ONE) -> void:
	var sheet := QuadMesh.new()
	sheet.size = size
	mesh = sheet
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _ready() -> void:
	_stage = SubViewport.new()
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_stage.msaa_3d = Viewport.MSAA_2X
	add_child(_stage)
	_eye = Camera3D.new()
	_eye.cull_mask = 0xFFFFF & ~(1 << 19)  # it does not see itself
	_stage.add_child(_eye)
	layers = 1 << 19
	_eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://shaders/mirror.gdshader")
	glass.set_shader_parameter("image", _stage.get_texture())
	material_override = glass
	_glass = glass


## The air in there is a bit cheaper than outside.
func use_light(env: Environment) -> void:
	var own: Environment = env.duplicate()
	own.volumetric_fog_enabled = false
	own.ssil_enabled = false
	own.ssao_enabled = false
	own.glow_enabled = false
	_eye.environment = own


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var seen := on and cam != null and to_local(cam.global_position).z > 0.0
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS if seen else SubViewport.UPDATE_DISABLED
	_glass.set_shader_parameter("dark", 0.0 if seen else 1.0)
	if not seen:
		return
	var want := Vector2i(get_viewport().get_visible_rect().size * HALF)
	if _stage.size != want:
		_stage.size = want
	var n := global_basis.z.normalized()
	var at := cam.global_position
	var b := cam.global_basis
	var flip := func(v: Vector3) -> Vector3: return v - n * 2.0 * v.dot(n)
	# The mirror image of a right hand is a left hand, so left and right are swapped back in the shader.
	_eye.global_transform = Transform3D(Basis(-(flip.call(b.x) as Vector3), flip.call(b.y), flip.call(b.z)), at - n * 2.0 * (at - global_position).dot(n))
	_eye.fov = cam.fov
	_eye.far = cam.far
	_eye.near = maxf(0.08, (at - global_position).dot(n) * 0.6)  # nothing of the wall it stands behind
