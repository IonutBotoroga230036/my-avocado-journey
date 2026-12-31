@warning_ignore_start("missing_tool")
class_name Underground
extends Level
## Below the compost heap. Nobody was there, so somebody has drawn it: the ground is cut open, and one
## can see everything that is in it. The lawn is at y = 0 and the cut is at z = 0.
##
## 30 units are one meter in here, two and a half times as much as in the garden, so that an avocado is
## as small as an avocado.

const BIN := Vector2(-27.2, 25.2)  ## where the wood around the heap begins and ends
const START := Vector3(-52.0, 0.0, Earth.WALK)
const ARROW := Vector2(-28.6, 1.4)  ## it points down
const HOME := Vector2(-19.0, -4.6)  ## somebody lives here
const HEART := Vector2(-1.0, 5.4)  ## it is hot in there
const REST := Vector2(13.0, -15.0)
const FELL := Vector2(4.0, -34.6)  ## this is where he wakes up
const LEMON := Vector2(-15.5, -39.0)
const COAT := Vector2(-28.4, -47.8)
const HOLE := -33.5  ## x of the place at the bottom. It is right below the arrow
const FLOOR := -108.75
## The worm's road, from the coat to the bottom. The same points are in tools/build_soil.py.
const ROAD: Array[Vector2] = [Vector2(-29, -47.5), Vector2(-20, -51), Vector2(0, -57.5), Vector2(17, -62.5), Vector2(26.5, -67), Vector2(24.5, -72.5), Vector2(10, -75.5), Vector2(-12, -78.5), Vector2(-36, -82), Vector2(-52, -85), Vector2(-58.5, -89), Vector2(-55, -94), Vector2(-40, -96.2), Vector2(-24, -97.6), Vector2(-13, -100.2), Vector2(-13.5, -104.6), Vector2(-20, -106.6), Vector2(-27, -107.4)]
const CHALK := Color(0.98, 0.95, 0.84)
const ROAD_WIDE := 1.75  ## from the middle of the road to its floor

## How bright it is, and which colour that has. Lamp, its strength, what comes from everywhere, its
## strength, how far one can see, what is left of the light behind that, and how well one can see him.
const MOODS := {
	"rain": [Color(0.62, 0.74, 1.0), 0.95, Color(0.42, 0.52, 0.85), 0.46, 60.0, 0.9, 2.4],
	"heap": [Color(1.0, 0.90, 0.76), 1.05, Color(0.62, 0.58, 0.70), 0.42, 26.0, 0.16, 0.72],
	"deep": [Color(1.0, 0.88, 0.72), 0.80, Color(0.58, 0.52, 0.66), 0.32, 19.0, 0.10, 0.72],
	"dark": [Color(0.72, 0.80, 1.0), 0.42, Color(0.46, 0.48, 0.70), 0.24, 7.5, 0.0, 0.5],
	"road": [Color(1.0, 0.92, 0.80), 0.95, Color(0.62, 0.60, 0.74), 0.42, 32.0, 0.22, 1.25],
	"bottom": [Color(1.0, 0.86, 0.66), 0.70, Color(0.62, 0.53, 0.60), 0.48, 30.0, 0.20, 0.95],
	"black": [Color(1, 1, 1), 0.0, Color(0.4, 0.4, 0.5), 0.0, 6.0, 0.0, 0.0]}

const HE := 1 << 1  ## the layer he is on

var earth: Earth
var front: Node3D  ## more lawn, for films that look at all of this from somewhere else
var belly: OmniLight3D  ## the seed shines a little. Down here that is a lot. It shines on everything but him, or nobody could see how brown he is
var rain := 0.9:
	set(value):
		rain = value
		if _rain:
			_rain.set_shader_parameter("much", rain)
			(get_node("Rain") as Node3D).visible = rain > 0.01
var labels: Array[Label3D] = []
var arrow: Node3D

var _lamp: DirectionalLight3D
var _window: MeshInstance3D
var _world: Environment
var _rain: ShaderMaterial
var _sky: ShaderMaterial
var _dome: MeshInstance3D
var _bolt := 0.0
var _face: OmniLight3D
var _mood := []
var _mix: Tween


func _build() -> void:
	bounds = AABB(Vector3(Earth.LEFT, Earth.LOW, -6.0), Vector3(Earth.WIDE * Earth.V, Earth.HIGH * Earth.V, 12.0))
	earth = Earth.new()
	add_child(earth)
	await earth.build()
	await Loading.breath(0.35)
	_build_light()
	await _build_garden()
	await Loading.breath(0.55)
	_build_grass()
	await Loading.breath(0.65)
	_build_weather()
	_write_on_it()
	await Loading.breath(0.75)
	await finish_building()
	Debris.bounds = AABB(Vector3(-220, Earth.LOW, -60), Vector3(440, 300, 90))
	Debris.floors = _ground_for_crumbs
	set_mood("rain", 0.0)


func _exit_tree() -> void:
	Debris.floors = Callable()


## They lie down in his tunnel, and everything else falls out of the picture.
func _ground_for_crumbs(p: Vector3) -> float:
	if p.z > -0.2 or p.z < -5.5:
		return 0.0 if p.y > -1.0 else -INF
	var at := Vector2(p.x, p.y)
	if absf(p.x - HOLE) < 7.2 and p.y < FLOOR + 1.0:  # the floor of the last room is not made of this
		return FLOOR
	if earth.is_open(at):
		return -INF
	for i in 6:
		at.y += Earth.V
		if earth.is_open(at):
			return at.y - 0.12
	return -INF


func floor_at(_at: Vector3) -> float:
	return Earth.LOW


func ceiling_at(_at: Vector3) -> float:
	return 900.0


func is_soft(at: Vector3) -> bool:
	return at.y < 0.3


func has_inside(_at: Vector3) -> bool:
	return true


func safe_place(near: Vector3) -> Vector3:
	return Vector3(near.x, maxf(near.y + 6.0, 1.0), Earth.WALK)


static func spot(at: Vector2, z := Earth.WALK) -> Vector3:
	return Vector3(at.x, at.y, z)


# --- light -----------------------------------------------------------------------------------------------

func _build_light() -> void:
	_world = (get_node("Light/World") as WorldEnvironment).environment.duplicate()
	(get_node("Light/World") as WorldEnvironment).environment = _world
	_lamp = get_node("Light/Lamp")
	_lamp.look_at_from_position(Vector3.ZERO, Vector3(0.28, -0.34, -0.90))
	belly = OmniLight3D.new()
	belly.light_color = Color(0.78, 1.0, 0.45)
	belly.light_energy = 1.3
	belly.omni_range = 7.0
	belly.omni_attenuation = 1.1
	belly.shadow_enabled = true
	belly.light_volumetric_fog_energy = 0.0
	belly.light_cull_mask = 0xFFFFF & ~HE
	add_child(belly)
	_face = OmniLight3D.new()
	_face.light_color = Color(1.0, 0.92, 0.82)
	_face.omni_range = 5.0
	_face.light_specular = 0.2
	_face.light_volumetric_fog_energy = 0.0
	_face.light_cull_mask = HE
	add_child(_face)


## Where his belly is.
func shine_from(at: Vector3) -> void:
	belly.global_position = at
	_face.global_position = at + Vector3(0.3, 0.9, 1.4)


## A lamp that somebody holds over the picture. It changes slowly, unless `seconds` is 0.
func set_mood(what: String, seconds := 2.0) -> void:
	var to: Array = MOODS[what]
	if _mix:
		_mix.kill()
	if _mood.is_empty() or seconds <= 0.0:
		_mood = to.duplicate()
		_apply_mood()
		return
	var from := _mood.duplicate()
	_mix = create_tween()
	_mix.tween_method(func(k: float) -> void:
		for i in to.size():
			_mood[i] = lerp(from[i], to[i], k)
		_apply_mood(), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _apply_mood() -> void:
	_lamp.light_color = _mood[0]
	_lamp.light_energy = _mood[1]
	_world.ambient_light_color = _mood[2]
	_world.ambient_light_energy = _mood[3]
	_face.light_energy = _mood[6]


## What the lamp is held over, every frame. `wet` is somewhere else where it should rain.
func look_here(at: Vector2, wet := Vector3.INF) -> void:
	earth.look.set_shader_parameter("lamp", Vector4(at.x, at.y, _mood[4], _mood[5]))
	if _dome:
		_dome.position = Vector3(at.x, -10.0, -40.0)
	_rain.set_shader_parameter("middle", wet if wet != Vector3.INF else Vector3(at.x, maxf(at.y, 0.0) + 8.0, -9.0))


func light_in_the_window(on: bool) -> void:
	((_window.mesh as BoxMesh).material as StandardMaterial3D).albedo_color = Color(1.25, 0.92, 0.50) if on else Color(0.07, 0.075, 0.12)


func lightning(strength := 1.0) -> void:
	_bolt = strength


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _sky == null:
		return
	_bolt = maxf(_bolt - delta * (1.6 if _bolt > 0.5 else 0.9), 0.0)
	_sky.set_shader_parameter("flash", _bolt * _bolt)


# --- everything above the ground ------------------------------------------------------------------------------

func _build_garden() -> void:
	var lawn := ShaderMaterial.new()
	lawn.shader = preload("res://shaders/lawn.gdshader")
	lawn.set_shader_parameter("wet", 1.0)
	var back := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(700, 300)
	back.mesh = plane
	back.material_override = lawn
	back.position = Vector3(0, -0.02, -150.0 - Earth.DEEP * Earth.V)
	add_child(back)
	front = Node3D.new()
	add_child(front)
	var near := MeshInstance3D.new()
	var plane2 := PlaneMesh.new()
	plane2.size = Vector2(700, 160)
	near.mesh = plane2
	near.material_override = lawn
	near.position = Vector3(0, -0.02, 80.0)
	front.add_child(near)
	front.visible = false
	var list := []
	for i in 6:
		list.append(["garden/garden_wall", Vector3(-190.0 + i * 64.0, 12.8, -84.0), 0.80, 0.0])
	list.append(["tree_out", Vector3(-96, 40, -150), 0.9, 0.6])
	list.append(["tree_out", Vector3(74, 34, -130), 0.8, 2.0])
	await _add_scenery(list)
	# The same heap as in the garden. The front of it is cut off.
	var g := VoxelGrid.load_vox("res://assets/props/garden/compost.vox")
	var v := (BIN.y - BIN.x) / g.nx
	var bin := MeshInstance3D.new()
	bin.mesh = VoxelMesher.whole_mesh(g, v, Vector3(-g.nx * 0.5, 0, -g.nz) * v)
	bin.material_override = VoxelBody.MATERIAL
	bin.position = Vector3((BIN.x + BIN.y) * 0.5, 0, -Earth.DEEP * Earth.V + 0.05)
	add_child(bin)
	_build_arrow()
	await Loading.breath()
	for n: Array in [[Vector3(-150, 60, -190), Vector3(120, 130, 40)], [Vector3(-60, 34, -230), Vector3(70, 70, 40)], [Vector3(60, 44, -240), Vector3(90, 90, 40)], [Vector3(160, 36, -210), Vector3(70, 72, 40)]]:
		_flat_box(n[0], n[1], Color(0.050, 0.058, 0.108), true)
		_flat_box(n[0] + Vector3.UP * ((n[1] as Vector3).y * 0.5 + 6.0), (n[1] as Vector3) * Vector3(0.7, 0.0, 0.7) + Vector3.UP * 12.0, Color(0.042, 0.050, 0.094), true)
	# Somebody is still awake.
	_window = _flat_box(Vector3(-124, 88, -169.4), Vector3(15, 15, 0.6), Color(1.25, 0.92, 0.50), true)
	for k: Array in [[Vector3(-124, 88, -169.0), Vector3(0.9, 15, 0.6)], [Vector3(-124, 88, -169.0), Vector3(15, 0.9, 0.6)]]:
		_flat_box(k[0], k[1], Color(0.10, 0.08, 0.08), true)


## Green paint on the wood, and it points down. It is the last one.
func _build_arrow() -> void:
	arrow = Node3D.new()
	add_child(arrow)
	for b: Array in [[Vector2(0, 1.4), Vector2(1.0, 3.6)], [Vector2(-0.8, -0.2), Vector2(0.9, 0.9)], [Vector2(0.8, -0.2), Vector2(0.9, 0.9)], [Vector2(-1.4, 0.5), Vector2(0.8, 0.8)], [Vector2(1.4, 0.5), Vector2(0.8, 0.8)], [Vector2(0, -0.8), Vector2(1.0, 1.0)]]:
		var mi := _flat_box(Vector3.ZERO, Vector3(b[1].x, b[1].y, 0.10), Color8(120, 170, 60), false)
		mi.reparent(arrow, false)
		mi.position = Vector3(b[0].x, b[0].y, 0)
	arrow.position = Vector3(BIN.x - 0.14, 3.7, -3.6)
	arrow.rotation.y = -PI * 0.5 + 0.0
	arrow.scale = Vector3(0.85, 0.85, 1.0)


func _build_grass() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/sway.gdshader")
	look.set_shader_parameter("tall", 1.0)
	look.set_shader_parameter("gust", 0.18)
	look.set_shader_parameter("wind_speed", 1.5)
	look.set_shader_parameter("rough", 0.5)
	look.set_shader_parameter("shine", 0.5)
	for part: Array in [[1500, -3.6, -46.0, 1.0, self], [170, -0.15, -1.2, 0.42, self], [900, 0.6, 34.0, 1.0, front]]:
		var spots: Array[Transform3D] = []
		var colors := PackedColorArray()
		for i in int(part[0]):
			var x := rng.randf_range(-118.0, 70.0) if part[4] == self and part[0] == 1500 else rng.randf_range(-69.0, 41.0)
			var z := lerpf(part[1], part[2], pow(rng.randf(), 1.6))
			if x > BIN.x - 0.8 and x < BIN.y + 0.8 and z > -58.0 and (z < 0.0 or part[0] == 170):
				continue
			if part[0] == 170 and (x < -69.0 or x > 41.0):
				continue
			var high := rng.randf_range(1.0, 2.3) * float(part[3])
			var turn := Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2)))
			spots.append(Transform3D(turn * Basis.from_scale(Vector3(2.0 * float(part[3]) + 0.4, high, 2.0 * float(part[3]) + 0.4)), Vector3(x, -0.05, z)))
			colors.append(Color8(56, 96, 42).lerp(Color8(116, 156, 66), rng.randf()).srgb_to_linear())
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = Garden.blade()
		mm.instance_count = spots.size()
		for i in spots.size():
			mm.set_instance_transform(i, spots[i])
			mm.set_instance_color(i, colors[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = look
		node.extra_cull_margin = 4.0
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		(part[4] as Node3D).add_child(node)


func _build_weather() -> void:
	_dome = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 560.0
	ball.height = 1120.0
	ball.radial_segments = 48
	ball.rings = 24
	_dome.mesh = ball
	_sky = ShaderMaterial.new()
	_sky.shader = preload("res://shaders/night_sky.gdshader")
	_sky.set_shader_parameter("clouds", 1.0)
	_sky.set_shader_parameter("moon", Vector3(0.3, 0.5, -0.8).normalized())
	_dome.material_override = _sky
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dome)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var streak := BoxMesh.new()
	streak.size = Vector3(0.05, 2.1, 0.05)
	mm.mesh = streak
	mm.instance_count = 1300
	for i in 1300:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(rng.randf_range(-23, 23), rng.randf_range(-17, 17), rng.randf_range(-23, 23))))
	_rain = ShaderMaterial.new()
	_rain.shader = preload("res://shaders/rain.gdshader")
	_rain.set_shader_parameter("dry", Vector4(BIN.x - 0.3, BIN.y + 0.3, 23.0, 1.0))
	_rain.set_shader_parameter("much", rain)
	_rain.set_shader_parameter("fast", 68.0)
	var node := MultiMeshInstance3D.new()
	node.name = "Rain"
	node.multimesh = mm
	node.material_override = _rain
	node.custom_aabb = AABB(Vector3(-2000, -2000, -2000), Vector3(4000, 4000, 4000))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(node)


# --- what is written on it --------------------------------------------------------------------------------------------

## It is a drawing, and he was seven, so there are words with arrows everywhere.
func _write_on_it() -> void:
	for i in Story.SOIL_WORDS.size():
		var l: Array = Story.SOIL_PLACES[i]
		var at := Vector2(l[0], l[1])
		write(Story.SOIL_WORDS[i], at, l[2], l[3], Color(0.22, 0.03, 0.02) if earth.what_is_at(at) == Earth.HOT else CHALK)


func write(text: String, at: Vector2, size := 1.0, turn := 0.0, color := CHALK) -> Label3D:
	var l := Label3D.new()
	l.text = tr(text)
	l.font = Ui.bold()
	l.font_size = 96
	l.outline_size = 0
	l.pixel_size = 0.0125 * size
	l.modulate = Color(color, 0.86)
	l.shaded = true  # in the dark nobody can read
	l.double_sided = false
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.alpha_scissor_threshold = 0.5
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	l.position = Vector3(at.x, at.y, -0.08)
	l.rotation.z = turn
	add_child(l)
	labels.append(l)
	return l


## Whoever digs through a word takes it away.
func rub_out(at: Vector2, radius: float) -> void:
	labels = labels.filter(func(one: Variant) -> bool: return is_instance_valid(one))
	for l: Label3D in labels.duplicate():
		var box := l.get_aabb()
		var half := Vector2(box.size.x, box.size.y) * 0.5
		var to := (at - Vector2(l.position.x, l.position.y)).rotated(-l.rotation.z).abs()
		if to.x < half.x * 0.8 + radius * 0.5 and to.y < half.y * 0.6 + radius * 0.5:
			labels.erase(l)
			var t := l.create_tween()
			t.tween_property(l, "modulate:a", 0.0, 0.3)
			t.tween_callback(l.queue_free)


## A point on the worm's road, 0 to its length in pieces. Between the points it is a smooth line.
static func road_at(s: float) -> Vector2:
	var n := ROAD.size()
	var i := clampi(int(s), 0, n - 2)
	var t := clampf(s - i, 0.0, 1.0)
	var b := ROAD[i]
	var c := ROAD[i + 1]
	var a := ROAD[i - 1] if i > 0 else b * 2.0 - c
	var d := ROAD[i + 2] if i + 2 < n else c * 2.0 - b
	return 0.5 * (2.0 * b + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t + (3.0 * b - a - 3.0 * c + d) * t * t * t)
