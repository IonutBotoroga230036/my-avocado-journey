class_name HiddenSticker
extends Node3D
## A sticker somebody lost. There is one on every shelf. Every one gives him a new look.

signal found(look: String)

var hero: Avocado
var look := "bio"
var inside: VoxelBody  ## it is in here: this has to break first

var _paper: MeshInstance3D
var _light: OmniLight3D
var _time := randf() * 6.0
var _free := true


## Puts it there, unless he has it already.
static func hide_at(parent: Node, who: Avocado, which: String, at: Vector3, in_what: VoxelBody = null) -> HiddenSticker:
	if Sticker.has(which):
		return null
	var s := HiddenSticker.new()
	s.hero = who
	s.look = which
	s.inside = in_what
	s.position = at
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(s)
	return s


func _ready() -> void:
	_paper = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.05, 0.7)
	_paper.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = Sticker.picture(self, Story.hero_name(), look)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.4
	mat.emission_enabled = true
	mat.emission_texture = mat.albedo_texture
	mat.emission_energy_multiplier = 0.35
	_paper.material_override = mat
	add_child(_paper)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.92, 0.7)
	_light.light_energy = 0.9
	_light.omni_range = 2.6
	add_child(_light)
	_free = inside == null
	visible = _free


func _process(delta: float) -> void:
	_time += delta
	if not _free:
		_free = not is_instance_valid(inside) or inside.is_queued_for_deletion() or inside.is_empty_at(global_position)
		visible = _free
		return
	_paper.rotation.y = _time * 1.7
	_paper.position.y = sin(_time * 2.4) * 0.12
	if not hero.controllable:
		return
	var chest := hero.global_position + Vector3.UP * 0.9
	var gap := global_position.distance_to(chest)
	if gap < 1.0:
		Debris.puff(global_position, Color("ffe9a8"), 14, 0.06, 3.0)
		found.emit(look)
		queue_free()
	elif gap < 2.2:
		global_position = global_position.move_toward(chest, delta * 9.0)
