class_name Coat
extends Node3D
## The skin of the other half, with the rest of the name on it. He does not need it any more.
##
## It holds a seed, it slides down a hill better than any sledge, and at the end somebody puts it down
## next to himself.

const V := HeroModel.BODY_VOXEL * HeroModel.UNIT * 1.10
const HIGH := 57.0 * V

var with_seed := false:
	set(value):
		with_seed = value
		if _seed:
			_seed.visible = value
			_shine.visible = value
var shine := 1.0

var _shell: Node3D
var _seed: MeshInstance3D
var _shine: OmniLight3D
var _time := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_shell = Node3D.new()
	add_child(_shell)
	var g := VoxelGrid.load_vox("res://assets/props/soil/coat.vox")
	var origin := Vector3(-g.nx * 0.5, -g.ny * 0.42, -g.nz * 0.5) * V
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(g, V, origin)
	mi.material_override = VoxelBody.PROP_MATERIAL
	_shell.add_child(mi)
	var label := MeshInstance3D.new()
	var look := StandardMaterial3D.new()
	label.mesh = Sticker.half(g, V, origin, false, look)
	look.albedo_texture = Sticker.picture(self, Story.hero_name(), "plain")
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	look.alpha_scissor_threshold = 0.5
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.roughness = 0.5
	label.material_override = look
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shell.add_child(label)
	_seed = MeshInstance3D.new()
	_seed.mesh = VoxelMesher.whole_mesh(Seed.cracked(), Seed.RADIUS * 2.0 / 28.0)
	_seed.material_override = VoxelBody.MATERIAL
	_seed.position = Vector3(0, -0.10, 0.05)
	_shell.add_child(_seed)
	_shine = OmniLight3D.new()
	_shine.light_color = Color(0.72, 1.0, 0.40)
	_shine.omni_range = 7.0
	_shine.light_energy = 1.6
	_shine.shadow_enabled = true
	_shine.light_volumetric_fog_energy = 0.0
	_shine.position = Vector3(0, 0.0, 0.85)
	_shell.add_child(_shine)
	with_seed = with_seed


func _process(delta: float) -> void:
	_time += delta
	_shine.light_energy = shine * (1.5 + 0.35 * sin(_time * 2.2))


## Like a boat, with the open side up and a bit to us. `at` is the ground below it.
func lie_down(at: Vector2, yaw := 0.0) -> void:
	_leave()
	global_transform = Transform3D(rests(yaw), Vector3(at.x, at.y + 0.30, Earth.WALK + 0.35))


static func rests(roll := 0.0) -> Basis:
	return Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.62) * Basis(Vector3.BACK, PI * 0.5)


## With his back to us, as if somebody was sitting there. Something shines out from the other side.
func cover(at: Vector2) -> void:
	_leave()
	global_transform = Transform3D(turned(PI + 0.62), stands_at(at))
	_seed.visible = false


## Upright, and turned to somebody: 0 is to us.
static func turned(yaw: float) -> Basis:
	return Basis(Vector3.RIGHT, -0.13) * Basis(Vector3.UP, yaw)


static func stands_at(at: Vector2) -> Vector3:
	return Vector3(at.x, at.y + HIGH * 0.42 - 0.03, Earth.WALK - 0.35)


## Like somebody who leans against a wall and looks at us.
static func sits() -> Basis:
	return Basis(Vector3.UP, -0.22) * Basis(Vector3.RIGHT, -0.16)


## Over his shoulders. It has always been a bit too big for one.
func carry(who: Avocado) -> void:
	if get_parent() != who.model:
		reparent(who.model, false)
	with_seed = false
	transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * 1.12), Vector3(0.0, 1.10, 0.10))


func _leave() -> void:
	var chapter := get_tree().get_first_node_in_group("game")
	if chapter and get_parent() != chapter:
		reparent(chapter, true)
	scale = Vector3.ONE
