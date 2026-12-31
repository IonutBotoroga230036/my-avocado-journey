class_name Shiny
extends Node3D
## A button, a coin, a key: whatever glitters. She has lost it on her way home, because she was
## carrying something better.

signal taken(which: Shiny)

const KINDS := ["shiny_button", "shiny_coin", "shiny_marble", "shiny_key", "shiny_ring", "shiny_star"]
const V := 0.075

static var _look: ShaderMaterial

var kind := 0
var who: Node3D  ## who can take it
var reach := 2.6
var spinning := true
var _mesh: MeshInstance3D
var _star: MeshInstance3D
var _light: OmniLight3D
var _time := randf() * 6.0
var _gone := false


static func put(parent: Node, which: int, at: Vector3, for_whom: Node3D) -> Shiny:
	var s := Shiny.new()
	s.kind = which % KINDS.size()
	s.who = for_whom
	parent.add_child(s)
	s.global_position = at
	return s


## Metal, with a light of its own, because it is night.
static func look() -> ShaderMaterial:
	if _look == null:
		_look = VoxelBody.MATERIAL.duplicate()
		_look.set_shader_parameter("rough", 0.22)
		_look.set_shader_parameter("shine", 0.9)
		_look.set_shader_parameter("through", 0.55)
	return _look


static func model(which: int, size := V) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.model("res://assets/props/garden/%s.vox" % KINDS[which % KINDS.size()], size)
	mi.material_override = look()
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return mi


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_mesh = model(kind)
	add_child(_mesh)
	_star = sparkle()
	add_child(_star)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.90, 0.62)
	_light.light_energy = 1.3
	_light.omni_range = 5.0
	add_child(_light)


## A little cross of light, always turned to the camera.
static func sparkle(size := 1.5) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var a := i * PI * 0.5
		var out := Vector3(cos(a), sin(a), 0)
		var side := Vector3(-out.y, out.x, 0) * 0.055
		for p: Vector3 in [side, out * 0.5, -side]:
			st.add_vertex(p * size)
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(2.4, 2.2, 1.6)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return mi


func _process(delta: float) -> void:
	_time += delta
	if spinning:
		_mesh.rotation.y = _time * 2.2
		_mesh.position.y = 0.16 * sin(_time * 2.6)
	var k := maxf(sin(_time * 2.9), 0.0)
	_star.scale = Vector3.ONE * (0.25 + k * k * 1.0)
	_star.position = Vector3(0.25, 0.35 + _mesh.position.y, 0.0)
	_light.light_energy = 1.0 + 0.7 * k
	if _gone or not is_instance_valid(who) or reach <= 0.0:
		return
	var gap := who.global_position + Vector3.UP * 1.2 - global_position
	if Vector2(gap.x, gap.z).length() < reach and absf(gap.y) < reach + 1.2:
		_gone = true
		Debris.puff(global_position, Color("ffe9a8"), 16, 0.07, 3.6)
		taken.emit(self)
