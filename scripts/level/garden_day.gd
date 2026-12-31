class_name GardenDay
extends Node
## The same garden with the light on, and in every time of the year.

## Lamp, its strength, what comes from everywhere, its strength, sky low and high, clouds,
## the lawn, the leaves, how many of them are gone, snow, where the sun stands.
const LOOKS := {
	"morning": [Color(1.0, 0.86, 0.66), 1.55, Color(0.62, 0.74, 0.98), 0.62, Color8(248, 222, 196), Color8(108, 164, 218), 0.30, Color(1.0, 1.02, 0.96), Color(1, 1, 1), 0.0, 0.0, Vector3(0.60, 0.42, -0.68)],
	"summer": [Color(1.0, 0.95, 0.84), 1.85, Color(0.62, 0.76, 1.0), 0.66, Color8(206, 230, 246), Color8(66, 138, 220), 0.24, Color(1.08, 1.06, 0.92), Color(1.05, 1.05, 0.95), 0.0, 0.0, Vector3(-0.42, 0.74, 0.52)],
	"spring": [Color(1.0, 0.95, 0.88), 1.70, Color(0.66, 0.78, 1.0), 0.68, Color8(214, 234, 246), Color8(92, 158, 226), 0.36, Color(1.06, 1.16, 0.92), Color(1.25, 1.30, 0.95), 0.10, 0.0, Vector3(-0.50, 0.62, 0.60)],
	"rain": [Color(0.78, 0.84, 0.96), 0.75, Color(0.62, 0.70, 0.84), 0.82, Color8(170, 182, 196), Color8(120, 136, 156), 1.0, Color(0.86, 0.94, 0.90), Color(0.9, 0.95, 0.95), 0.0, 0.0, Vector3(-0.50, 0.66, 0.56)],
	"autumn": [Color(1.0, 0.84, 0.62), 1.60, Color(0.70, 0.72, 0.90), 0.60, Color8(244, 220, 190), Color8(120, 164, 208), 0.44, Color(1.22, 0.98, 0.66), Color(3.0, 1.15, 0.45), 0.30, 0.0, Vector3(-0.62, 0.44, 0.64)],
	"winter": [Color(1.0, 0.94, 0.88), 1.25, Color(0.70, 0.80, 1.0), 0.78, Color8(228, 236, 246), Color8(150, 182, 216), 0.62, Color(0.9, 0.95, 1.0), Color(0.8, 0.8, 0.8), 0.86, 1.0, Vector3(-0.60, 0.40, 0.68)],
	"evening": [Color(1.0, 0.74, 0.46), 1.70, Color(0.66, 0.66, 0.96), 0.60, Color8(255, 206, 150), Color8(112, 134, 206), 0.34, Color(1.10, 1.0, 0.84), Color(1.15, 1.0, 0.85), 0.0, 0.0, Vector3(-0.78, 0.30, 0.55)]}

const SUMMER_ONLY := ["Pumpkin", "PumpkinB", "PumpkinC", "TomA", "TomB", "TomC", "SaladA", "SaladB", "SaladC", "SaladD", "CarrotA", "CarrotB", "CarrotC", "CarrotD"]
const TREES: Array[Vector2] = [Vector2(170, 74), Vector2(156, 158), Vector2(64, 172), Vector2(-30, 150), Vector2(178, -10)]  ## of the neighbours

var garden: Garden
var world: Environment
var sun: DirectionalLight3D
var now := "morning"
var more: Array[ShaderMaterial] = []  ## whatever else has leaves

var _sky: ShaderMaterial
var _green: Array[Node3D] = []


func set_up(in_: Garden) -> void:
	garden = in_
	garden.set_process(false)
	world = garden._world
	sun = garden._moon
	world.background_mode = Environment.BG_COLOR
	world.volumetric_fog_enabled = false
	world.glow_intensity = 0.5
	world.glow_hdr_threshold = 1.25
	sun.light_specular = 0.35
	sun.shadow_enabled = true
	garden._disc.visible = false
	_sky = ShaderMaterial.new()
	_sky.shader = preload("res://shaders/day_sky.gdshader")
	garden._dome.material_override = _sky
	(garden.get_node("Rain") as Node3D).visible = false
	garden._fireflies.set_shader_parameter("much", 0.0)
	var tones := [Color8(206, 176, 150), Color8(182, 116, 94), Color8(222, 214, 200), Color8(170, 132, 106), Color8(196, 150, 128)]
	for n in garden.get_children():
		if n is OmniLight3D:  # nobody needs them now
			(n as OmniLight3D).visible = false
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is BoxMesh:
			var look := ((n as MeshInstance3D).mesh as BoxMesh).material as StandardMaterial3D
			if look and look.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
				look.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
				var c := look.albedo_color
				if c.get_luminance() < 0.2:
					look.albedo_color = Color8(150, 82, 66) if c.r < 0.05 else tones[absi(hash((n as Node3D).position.snappedf(1.0))) % tones.size()]
				else:
					look.albedo_color = Color8(120, 150, 170)
	for n: String in SUMMER_ONLY:
		if garden.body(n):
			_green.append(garden.body(n))
	for n in garden.get_children():
		if n is MeshInstance3D and not n is VoxelBody:
			for at: Vector2 in TREES:
				if Vector2((n as Node3D).position.x, (n as Node3D).position.z).distance_to(at) < 0.5:
					_green.append(n)
	season("morning")


func season(what: String) -> void:
	now = what
	world.volumetric_fog_enabled = false  # the settings switch it on again
	for n in _green:  # nothing grows in the snow, and apples do not hang there, either
		n.visible = what != "winter"
	var l: Array = LOOKS[what]
	sun.light_color = l[0]
	sun.light_energy = l[1]
	var from := (l[11] as Vector3).normalized()
	sun.look_at_from_position(from * 100.0, Vector3.ZERO)
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = l[2]
	world.ambient_light_energy = l[3]
	world.background_color = l[4]
	_sky.set_shader_parameter("low", l[4])
	_sky.set_shader_parameter("high", l[5])
	_sky.set_shader_parameter("clouds", l[6])
	_sky.set_shader_parameter("sun", from)
	_sky.set_shader_parameter("shine", Color(l[0]).lightened(0.25))
	_sky.set_shader_parameter("white", Color(0.80, 0.84, 0.90) if what == "rain" else Color(1, 1, 1).lerp(l[0], 0.35))
	var lawn: Color = l[7]
	var leaves: Color = l[8]
	garden._lawn.set_shader_parameter("tint", Vector3(lawn.r, lawn.g, lawn.b))
	garden._lawn.set_shader_parameter("snow", l[10])
	garden._lawn.set_shader_parameter("wet", 1.0 if what == "rain" else 0.0)
	for m in garden._swaying:
		m.set_shader_parameter("tint", Vector3(lawn.r, lawn.g, lawn.b) if m == garden._swaying[0] else Vector3.ONE)
		m.set_shader_parameter("snow", l[10])
	garden._crown.set_shader_parameter("tint", Vector3(leaves.r, leaves.g, leaves.b))
	garden._crown.set_shader_parameter("gone", l[9])
	garden._crown.set_shader_parameter("snow", l[10])
	for m in more:
		m.set_shader_parameter("snow", float(l[10]) * 0.8)
	garden._pond.set_shader_parameter("moonlight", 0.0)
	garden._pond.set_shader_parameter("rain", 1.0 if what == "rain" else 0.0)


func sun_from(where: Vector3) -> void:
	sun.look_at_from_position(where.normalized() * 100.0, Vector3.ZERO)
	_sky.set_shader_parameter("sun", where.normalized())


## The sun in the sky, with rays, wherever somebody has drawn it. The light still comes from where it has to.
func draw_the_sun(where: Vector3) -> void:
	_sky.set_shader_parameter("sun", where.normalized())
	_sky.set_shader_parameter("rays", 1.0)


## The sky goes where somebody looks at it from.
func look_from(at: Vector3) -> void:
	garden._dome.position = at + Vector3.DOWN * 20.0
