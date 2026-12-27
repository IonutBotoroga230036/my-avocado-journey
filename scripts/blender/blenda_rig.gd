class_name BlendaRig
extends Node3D
## BLENDA, from the rubber feet to the lid. A steel jar would have been cheaper, but then nobody
## could see her work. Her face is the display.

enum Face { ASLEEP, IDLE, HUNGRY, GLEE, JAM, HOT, ANGRY, TURBO, SAD, OFF }

const DIR := "res://assets/props/counter/%s.vox"
const V := 0.2
const JAR_AT := 7.0  ## where the glass begins
const TALL := 13.2
const RIM := JAR_AT + TALL  ## the top of it
const MOUTH := 4.1  ## how wide it is up there, from the middle
const BUTTON := Vector3(0, 2.1, 4.35)
const FACES := {
	Face.ASLEEP: ["...............", "...............", ".####.....####.", "...............", "...............", "......###......"],
	Face.IDLE: ["..##.......##..", "..##.......##..", "..##.......##..", "...............", "....#.....#....", ".....#####....."],
	Face.HUNGRY: ["..##.......##..", "..##.......##..", "...............", "....#######....", "....#######....", ".....#####....."],
	Face.GLEE: ["..##.......##..", ".#..#.....#..#.", "...............", "....#######....", "....#.....#....", ".....#####....."],
	Face.JAM: [".#.#.......#.#.", "..#.........#..", ".#.#.......#.#.", "...............", "...#.#.#.#.#...", "....#.#.#.#...."],
	Face.HOT: [".#...........#.", "..##.......##..", ".#...........#.", "....#######....", "....#######....", "....#######...."],
	Face.ANGRY: [".#...........#.", "..##.......##..", "..##.......##..", "...............", ".....#####.....", "....#.....#...."],
	Face.TURBO: ["#...#..#..#...#", "##.##.#.#..#.#.", "#.#.#.###...#..", "#...#.#.#..#.#.", "#...#.#.#.#...#", "..............."],
	Face.SAD: ["...............", "..##.......##..", "..##.......##..", "...............", ".....#####.....", "....#.....#...."],
	Face.OFF: ["...............", "...............", "...............", "...............", "...............", "..............."]}
const COLORS := {Face.JAM: Color(1.0, 0.86, 0.25), Face.HOT: Color(1.0, 0.25, 0.12), Face.ANGRY: Color(1.0, 0.36, 0.20), Face.TURBO: Color(1.0, 0.22, 0.16), Face.SAD: Color(0.45, 0.70, 1.0)}
const AMBER := Color(1.0, 0.66, 0.24)

var face := Face.IDLE:
	set(value):
		if value != face:
			face = value
			_draw_face()
var spin := 0.0  ## of the blades, in turns per second
var shake := 0.0
var full := 0.0:  ## 0..1, how much is in there already
	set(value):
		full = value
		_show_mash()
var pop := 0.0  ## 0 = the button is where it belongs, 1 = it sticks out and wants to be pressed
var cracks := 0  ## in the glass
var glow := 0.0  ## something hot is in there
var talking := 0.0  ## seconds

var body: Node3D  ## hops, leans
var jar: Node3D
var lid: Node3D
var blades: Node3D
var button: Node3D
var ribbon: Node3D  ## what the seed or anything else rides on, when it goes round in there

var _screen: ImageTexture
var _lcd: StandardMaterial3D
var _screen_light: OmniLight3D
var _mash: MeshInstance3D
var _mash_look: ShaderMaterial
var _glass: MeshInstance3D
var _glass_look: StandardMaterial3D
var _lines: MeshInstance3D
var _button_look: ShaderMaterial
var _hot: OmniLight3D
var _blink := 2.0
var _time := 0.0
var _shut := false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	body = Node3D.new()
	add_child(body)
	_part(body, "blenda_base", Vector3(23, 0, 23))
	button = Node3D.new()
	button.position = BUTTON
	body.add_child(button)
	var knob := _part(button, "blenda_button", Vector3(10, 6, 0))
	_button_look = VoxelBody.MATERIAL.duplicate()
	knob.material_override = _button_look
	jar = Node3D.new()
	jar.position.y = JAR_AT
	body.add_child(jar)
	_part(jar, "blenda_jar", Vector3(23, 0, 23))
	blades = Node3D.new()
	blades.position.y = 0.7
	jar.add_child(blades)
	var steel := _part(blades, "blenda_blades", Vector3(15, 0, 15))
	steel.material_override = VoxelBody.SHINY.metal.duplicate()
	(steel.material_override as ShaderMaterial).set_shader_parameter("see_through", 0.0)
	lid = Node3D.new()
	lid.position.y = TALL
	jar.add_child(lid)
	_part(lid, "blenda_lid", Vector3(22, 0, 22))
	ribbon = Node3D.new()
	jar.add_child(ribbon)
	_make_glass()
	_make_mash()
	_make_screen()
	_hot = OmniLight3D.new()
	_hot.light_color = Color(1.0, 0.32, 0.10)
	_hot.light_energy = 0.0
	_hot.omni_range = 18.0
	_hot.position.y = 5.0
	jar.add_child(_hot)
	_show_mash()


func _part(parent: Node3D, what: String, middle: Vector3) -> MeshInstance3D:
	var g := VoxelGrid.load_vox(DIR % what)
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(g, V, -middle * V)
	mi.material_override = VoxelBody.MATERIAL
	parent.add_child(mi)
	return mi


func _make_glass() -> void:
	_glass = MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 4.12
	tube.bottom_radius = 3.35
	tube.height = TALL - 0.4
	tube.radial_segments = 16
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	_glass.mesh = tube
	_glass_look = KidsRoom.clear_glass(Color(0.80, 0.93, 1.0, 0.13))
	_glass.material_override = _glass_look
	_glass.position.y = TALL * 0.5
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	jar.add_child(_glass)
	_lines = MeshInstance3D.new()
	_lines.mesh = ImmediateMesh.new()
	_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color(0.94, 0.98, 1.0)
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	_lines.material_override = white
	jar.add_child(_lines)
	# How much fits in there. Nobody has ever checked.
	for i in 4:
		for k in 2:
			var mark := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(1.6 if k == 0 else 0.9, 0.10, 0.06)
			box.material = white
			mark.mesh = box
			var y := 2.6 + i * 2.6 + k * 1.3
			mark.position = Vector3(-1.4 if k == 0 else -1.05, y, lerpf(3.35, 4.12, y / TALL) - 0.06)
			mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			jar.add_child(mark)


func _make_mash() -> void:
	_mash = MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 1.0
	tube.bottom_radius = 0.94
	tube.height = 1.0
	tube.radial_segments = 16
	tube.rings = 1
	_mash.mesh = tube
	_mash_look = ShaderMaterial.new()
	_mash_look.shader = Shader.new()
	_mash_look.shader.code = """shader_type spatial;
uniform float turn = 0.0;
uniform float heat = 0.0;
varying vec3 at;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { at = VERTEX; }
void fragment() {
	float a = atan(at.z, at.x) / 6.2832 + 0.5;
	float r = length(at.xz);
	vec2 p = floor(vec2(fract(a + turn) * 40.0, (at.y + r * 0.8) * 16.0));
	float h = hash(p);
	vec3 c = mix(vec3(0.62, 0.13, 0.04), vec3(0.82, 0.24, 0.08), h);  // no avocado in it so far
	c = mix(c, vec3(0.16, 0.30, 0.06), step(0.93, h));
	c = mix(c, vec3(0.93, 0.90, 0.80), step(0.76, hash(p + 7.0)) * step(h, 0.7));
	ALBEDO = c;
	EMISSION = vec3(1.0, 0.18, 0.02) * heat * (0.5 + h * 0.6);
	ROUGHNESS = 0.45;
}"""
	_mash.material_override = _mash_look
	jar.add_child(_mash)


func _make_screen() -> void:
	_screen = ImageTexture.create_from_image(Image.create(15, 6, false, Image.FORMAT_RGBA8))
	_lcd = StandardMaterial3D.new()
	_lcd.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lcd.albedo_texture = _screen
	_lcd.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_lcd.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	var quad := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(5.7, 2.28)
	quad.mesh = plane
	quad.material_override = _lcd
	quad.position = Vector3(0, 24.0 * V, 15.15 * V)
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(quad)
	_screen_light = OmniLight3D.new()
	_screen_light.light_color = AMBER
	_screen_light.light_energy = 1.2
	_screen_light.omni_range = 9.0
	_screen_light.position = Vector3(0, 24.0 * V, 5.4)
	body.add_child(_screen_light)
	_draw_face()


func _draw_face() -> void:
	if _screen == null:
		return
	var color: Color = COLORS.get(face, AMBER)
	var rows: Array = FACES[face]
	var img := Image.create(15, 6, false, Image.FORMAT_RGBA8)
	for y in 6:
		for x in 15:
			var lit: bool = (rows[y] as String)[x] == "#"
			if _shut and y < 3 and face in [Face.IDLE, Face.HUNGRY, Face.GLEE, Face.ANGRY, Face.SAD]:
				lit = y == 2 and (rows[1] as String)[x] == "#"
			if lit:
				img.set_pixel(x, y, color)
	_screen.update(img)
	_lcd.albedo_color = Color.WHITE * 2.3
	_screen_light.light_color = color


## Zero and a bit: nothing in there, and still nobody can look at the bottom of it.
func _show_mash() -> void:
	if _mash == null:
		return
	var high := 0.3 + 7.6 * full
	_mash.visible = full > 0.01
	_mash.position.y = 0.6 + high * 0.5
	var r := lerpf(3.35, 4.12, high / TALL) - 0.16
	_mash.scale = Vector3(r, high, r)


## So many cracks in the glass, always the same ones.
func crack(many: int) -> void:
	cracks = many
	var im: ImmediateMesh = _lines.mesh
	im.clear_surfaces()
	if many <= 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for star in many:
		var a0 := PI * 0.5 + (star - 1.0) * 1.15 + 0.25
		var y0 := 5.2 + rng.randf_range(-1.6, 2.6)
		for arm in 8:
			var a := a0
			var y := y0
			var way := arm * TAU / 8.0 + rng.randf_range(-0.3, 0.3)
			for step in rng.randi_range(3, 6):
				var na := a + cos(way) * 0.17
				var ny := clampf(y + sin(way) * 0.85, 0.4, TALL - 0.8)
				_line(im, _on_glass(a, y), _on_glass(na, ny), 0.085 - step * 0.010)
				a = na
				y = ny
				way += rng.randf_range(-0.7, 0.7)
	im.surface_end()


func _on_glass(a: float, y: float) -> Vector3:
	var r := lerpf(3.35, 4.12, y / TALL) + 0.05
	return Vector3(cos(a) * r, y, sin(a) * r)


func _line(im: ImmediateMesh, a: Vector3, b: Vector3, wide: float) -> void:
	var out := Vector3(a.x, 0, a.z).normalized()
	var side := (b - a).cross(out).normalized() * maxf(wide, 0.03)
	for p: Vector3 in [a - side, b - side, b + side, a - side, b + side, a + side]:
		im.surface_add_vertex(p)


func mouth() -> Vector3:
	return jar.global_transform * Vector3(0, TALL, 0)


func button_place() -> Vector3:
	return button.global_position + button.global_basis.z * 0.6


func _process(delta: float) -> void:
	_time += delta
	blades.rotation.y += spin * TAU * delta
	_mash_look.set_shader_parameter("turn", fposmod(blades.rotation.y / TAU * 0.35, 1.0))
	_mash_look.set_shader_parameter("heat", glow)
	_hot.light_energy = glow * 7.0 * (0.85 + 0.15 * sin(_time * 17.0))
	_glass_look.albedo_color = Color(0.80, 0.93, 1.0, 0.13).lerp(Color(1.0, 0.45, 0.25, 0.32), glow * 0.7)
	var rough := shake + 0.10 * clampf(spin / 6.0, 0.0, 1.0)
	jar.position = Vector3(sin(_time * 71.0) * 0.10 * rough, JAR_AT + absf(sin(_time * 53.0)) * 0.10 * rough, cos(_time * 63.0) * 0.10 * rough)
	jar.rotation = Vector3(sin(_time * 47.0), 0, cos(_time * 59.0)) * 0.012 * rough
	button.position = BUTTON + Vector3(0, 0, 0.95 * pop * (1.0 + 0.10 * sin(_time * 15.0)))
	_button_look.set_shader_parameter("flash", 0.0)
	button.scale = Vector3.ONE * (1.0 + 0.16 * pop * (0.5 + 0.5 * sin(_time * 12.0)))
	(button.get_child(0) as MeshInstance3D).set_instance_shader_parameter("tint", Color.WHITE.lerp(Color(2.4, 1.9, 0.7), pop * (0.5 + 0.5 * sin(_time * 12.0))))
	_screen_light.light_energy = 0.0 if face == Face.OFF else 1.4 + 0.5 * sin(_time * 9.0) * clampf(shake, 0.0, 1.0)
	talking -= delta
	_blink -= delta
	var shut := _blink < 0.0 or (talking > 0.0 and fmod(_time, 0.24) < 0.07 and false)
	if _blink < -0.13:
		_blink = randf_range(1.6, 4.4)
	if shut != _shut:
		_shut = shut
		_draw_face()
