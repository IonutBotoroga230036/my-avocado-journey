class_name Basin
extends Node3D
## The sink, full to a hand below the edge, with tomatoes in it that go round and round.
##
## He can not swim. But with an ice cube in his belly the water freezes under his feet, and then all
## he has to do is not to stand still. Without it he can hop from one tomato to the next. And when he
## is halfway across, somebody pulls the plug.

signal fell_in(at: Vector3)
signal plug_pulled
signal bumped  ## into a tomato

const JET := Vector2(0.0, -3.4)
const FLOE := 7.0  ## seconds a piece of ice stays
const APART := 1.05  ## a new one every so many units
const MOST := 90
const FAT := 2.65  ## a tomato, from its middle
const ROUND := Vector2(12.6, 7.2)  ## the way they swim
const CALM := 0.13  ## radians per second
const WILD := 0.62

var hero: Avocado
var counter: Counter
var icy := false  ## is there an ice cube in his belly?
var whirl := 0.0
var level_y := Counter.WATER

var _want_whirl := 0.0
var _look: ShaderMaterial
var _surface: MeshInstance3D
var _jet: MeshInstance3D
var _ground: StaticBody3D  ## what he walks on while the water freezes under him. It is there for nobody else
var _tomatoes: Array[AnimatableBody3D] = []
var _turn := 0.0
var _kick: Array[Vector2] = []  ## pushed out of their way, and slowly back
var _sink: Array[float] = []  ## how far down he pushes them
var _floes: Array[MeshInstance3D] = []
var _age: Array[float] = []
var _big: Array[float] = []
var _next := 0
var _last := Vector3.INF
var _bump := 0.0
var _wet := false
var _noise: AudioStreamPlayer3D
var _splash := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	var c := Counter.SINK.get_center()
	_look = ShaderMaterial.new()
	_look.shader = preload("res://shaders/water.gdshader")
	_surface = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Counter.SINK.size - Vector2(0.4, 0.4)
	_surface.mesh = plane
	_surface.material_override = _look
	_surface.position = Vector3(c.x, level_y, c.y)
	_surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_surface)
	_ground = StaticBody3D.new()
	_ground.collision_layer = 0
	_ground.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(Counter.SINK.size.x, 1.0, Counter.SINK.size.y)
	shape.shape = box
	shape.position = Vector3(c.x, -0.5, c.y)
	_ground.add_child(shape)
	add_child(_ground)
	_make_jet()
	_make_tomatoes()
	_make_floes()
	_noise = Sfx.ambience("stream", self, Vector3(JET.x, 0, JET.y), 0.5, 26.0)


func _make_jet() -> void:
	_jet = MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.62
	tube.bottom_radius = 0.85
	tube.height = 10.4
	tube.radial_segments = 8
	tube.rings = 1
	_jet.mesh = tube
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = "shader_type spatial;\nrender_mode cull_back;\nfloat hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }\nvoid fragment() { vec2 p = floor(vec2(UV.x * 10.0, UV.y * 34.0 - TIME * 46.0)); float h = hash(p); ALBEDO = mix(vec3(0.42, 0.70, 0.78), vec3(0.95, 0.99, 1.0), step(0.62, h)); ROUGHNESS = 0.1; ALPHA = 0.86; }"
	_jet.material_override = mat
	_jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_jet.position = Vector3(JET.x, level_y + 5.2, JET.y)
	add_child(_jet)


func _make_tomatoes() -> void:
	var g := VoxelGrid.load_vox("res://assets/props/counter/tomato.vox")
	for i in 5:
		var b := AnimatableBody3D.new()
		b.sync_to_physics = false
		b.collision_layer = 0b10
		b.collision_mask = 0
		var shape := CollisionShape3D.new()
		var tube := CylinderShape3D.new()
		tube.radius = FAT - 0.25
		tube.height = 4.2
		shape.shape = tube
		b.add_child(shape)
		var mi := MeshInstance3D.new()
		mi.mesh = VoxelMesher.whole_mesh(g, 0.19)
		mi.material_override = VoxelBody.PROP_MATERIAL
		mi.rotation = Vector3(0.12 * sin(i * 2.0), i * 1.3, 0.12 * cos(i * 3.0))
		b.add_child(mi)
		add_child(b)
		_tomatoes.append(b)
		_kick.append(Vector2.ZERO)
		_sink.append(0.0)
		b.global_position = _seat(i)


func _make_floes() -> void:
	var pal := VoxelGrid.make_palette({1: Color8(226, 244, 252), 2: Color8(190, 224, 242), 3: Color8(246, 252, 255)})
	var meshes: Array[Mesh] = []
	for n in 4:
		var g := VoxelGrid.create(Vector3i(15, 2, 15), pal)
		for z in 15:
			for x in 15:
				var a := atan2(z - 7.0, x - 7.0)
				var r := 5.6 + 1.1 * sin(a * 3.0 + n * 1.7) + 0.8 * sin(a * 5.0 + n)
				if Vector2(x - 7.0, z - 7.0).length() < r:
					g.cells[g.index(x, 1, z)] = 3 if hash(Vector2i(x + n * 9, z)) % 7 == 0 else 1
					g.cells[g.index(x, 0, z)] = 2
		meshes.append(VoxelMesher.whole_mesh(g, 0.2, Vector3(-1.5, -0.4, -1.5)))
	for i in MOST:
		var mi := MeshInstance3D.new()
		mi.mesh = meshes[i % 4]
		mi.material_override = VoxelBody.MATERIAL
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		mi.visible = false
		add_child(mi)
		_floes.append(mi)
		_age.append(99.0)
		_big.append(1.0)


## How high the water stands here. For somebody with a boat.
func water_at(at: Vector3) -> float:
	return level_y if Counter.SINK.has_point(Vector2(at.x, at.z)) else -INF


## Dinner needs its tomatoes. Everything starts to turn.
func pull_the_plug() -> void:
	if _want_whirl > 0.0:
		return
	_want_whirl = 1.0
	Sfx.play_at("cork", Vector3(JET.x, level_y, JET.y), 1.3, 0.6)
	Sfx.play_at("gurgle", Vector3(JET.x, level_y, JET.y), 1.2)
	plug_pulled.emit()


func fill_up() -> void:
	_want_whirl = 0.0
	whirl = 0.0
	level_y = Counter.WATER
	_wet = false
	for i in _age.size():
		_age[i] = 99.0
		_floes[i].visible = false


func _seat(i: int) -> Vector3:
	var c := Counter.SINK.get_center()
	var a := _turn + i * TAU / 5.0
	var k := 1.0 - 0.22 * whirl
	return Vector3(c.x + cos(a) * ROUND.x * k + _kick[i].x, level_y + 0.55 - _sink[i], c.y + sin(a) * ROUND.y * k + _kick[i].y)


func _physics_process(delta: float) -> void:
	if hero == null:
		return
	whirl = move_toward(whirl, _want_whirl, delta * 0.55)
	level_y = move_toward(level_y, Counter.WATER - 1.1 * _want_whirl, delta * 0.10)
	_surface.position.y = level_y
	_look.set_shader_parameter("whirl", whirl)
	_look.set_shader_parameter("jet_on", 1.0 - whirl)
	_jet.visible = whirl < 0.95
	_jet.scale = Vector3(1.0 - whirl, 1.0, 1.0 - whirl).max(Vector3.ONE * 0.02)
	_jet.position.y = level_y + 5.2
	if is_instance_valid(_noise):
		_noise.volume_db = linear_to_db(0.5 * (1.0 - whirl) + 0.02)
	_turn += lerpf(CALM, WILD, whirl) * delta
	_bump -= delta
	_move_tomatoes(delta)
	_carry_him(delta)
	_grow_ice(delta)
	_spray(delta)


func _move_tomatoes(delta: float) -> void:
	var at := hero.global_position
	for i in _tomatoes.size():
		var t := _tomatoes[i]
		var gap := Vector2(at.x - t.global_position.x, at.z - t.global_position.z)
		var on_top := gap.length() < FAT and at.y > t.global_position.y + 1.6 and at.y < t.global_position.y + 3.0 and hero.is_on_floor()
		_sink[i] = move_toward(_sink[i], 0.75 if on_top else 0.0, delta * (1.1 if on_top else 0.8))
		_kick[i] = _kick[i].lerp(Vector2.ZERO, 1.0 - exp(-0.9 * delta))
		t.global_position = _seat(i)
		var mi := t.get_child(1) as Node3D
		mi.rotation.y += lerpf(0.12, 1.1, whirl) * delta
		mi.rotation.x = lerpf(mi.rotation.x, (0.16 * gap.y if on_top else 0.10 * sin(_turn * 5.0 + i)), 1.0 - exp(-4.0 * delta))
		mi.rotation.z = lerpf(mi.rotation.z, (-0.16 * gap.x if on_top else 0.10 * cos(_turn * 4.0 + i)), 1.0 - exp(-4.0 * delta))
		var chest := t.global_position.y + 2.1
		if not icy or _bump > 0.0 or gap.length() > FAT + 0.42 or at.y > chest - 0.2:
			continue
		# He is on skates, and a tomato is made of rubber.
		var way := Vector3(gap.x, 0, gap.y).normalized()
		var speed := Vector3(hero.velocity.x, 0, hero.velocity.z)
		if speed.dot(way) > -3.0:
			continue
		_bump = 0.25
		var back := speed.bounce(way) * 0.92 + way * 2.5
		hero.velocity = Vector3(back.x, maxf(hero.velocity.y, 3.5), back.z)
		_kick[i] -= Vector2(way.x, way.z) * clampf(speed.length() * 0.22, 0.8, 3.4)
		hero.model.squash(0.35)
		Sfx.play_at("boing", t.global_position, 0.7, 0.9)
		Sfx.play_at("splash", t.global_position, 0.4, 1.5)
		Stats.add("tomatoes")
		bumped.emit()


## Is he on it, or in it?
func _carry_him(delta: float) -> void:
	var at := hero.global_position
	var over := Counter.SINK.has_point(Vector2(at.x, at.z))
	_ground.position.y = level_y
	_ground.collision_layer = Avocado.STAIRS if icy and at.y > level_y - 0.35 else 0
	if not over:
		_last = Vector3.INF
		_wet = false
		return
	var standing := icy and at.y < level_y + 0.35
	if standing and hero.controllable:
		if _last == Vector3.INF or Vector2(at.x - _last.x, at.z - _last.z).length() > APART:
			_freeze(at)
		if whirl > 0.0:  # round and round, and a little bit down
			var to := Vector2(at.x - JET.x, at.z - JET.y)
			var d := maxf(to.length(), 1.0)
			var flow := Vector2(-to.y, to.x) / d * 7.5 - to / d * 8.5 * clampf(9.0 / d, 0.4, 1.0)
			hero.velocity += Vector3(flow.x, 0, flow.y) * whirl * delta
	elif at.y < level_y - 0.55 and not _wet:
		_wet = true
		Sfx.play_at("splash", at, 1.1)
		Debris.puff(Vector3(at.x, level_y + 0.3, at.z), Color("cfeaf4"), 34, 0.14, 5.0, Vector3.UP * 6.0)
		fell_in.emit(at)


func _freeze(at: Vector3) -> void:
	_last = at
	# One under his feet, and one where he is going.
	var ahead := Vector3(hero.velocity.x, 0, hero.velocity.z) * 0.07
	for spot: Vector3 in [at + ahead, at + ahead * 2.2]:
		if not Counter.SINK.grow(-0.8).has_point(Vector2(spot.x, spot.z)):
			continue
		var mi := _floes[_next]
		mi.position = Vector3(spot.x + randf_range(-0.3, 0.3), level_y + 0.02, spot.z + randf_range(-0.3, 0.3))
		mi.rotation.y = randf() * TAU
		mi.scale = Vector3.ONE * 0.05
		mi.visible = true
		_age[_next] = 0.0
		_big[_next] = randf_range(0.9, 1.35)
		_next = (_next + 1) % MOST
	Sfx.play_at("freeze", at, 0.28, randf_range(1.5, 2.1))


func _grow_ice(delta: float) -> void:
	for i in MOST:
		if not _floes[i].visible:
			continue
		_age[i] += delta
		var k := smoothstep(0.0, 0.16, _age[i]) * (1.0 - smoothstep(FLOE - 1.2, FLOE, _age[i]))
		_floes[i].scale = Vector3(k, 1.0, k) * _big[i] + Vector3.ONE * 0.001
		_floes[i].position.y = level_y + 0.02 + 0.03 * sin(_age[i] * 3.0 + i)
		if _age[i] >= FLOE:
			_floes[i].visible = false


func _spray(delta: float) -> void:
	_splash -= delta
	if _splash > 0.0 or whirl > 0.9 or absf(hero.global_position.x) > 40.0:
		return
	_splash = 0.05
	Debris.puff(Vector3(JET.x, level_y + 0.2, JET.y), Color("dff3fb"), 1, 0.12, 2.6, Vector3.UP * 4.5)
