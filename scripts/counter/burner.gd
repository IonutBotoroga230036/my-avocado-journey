class_name Burner
extends Node3D
## One flame of the stove. It roars, it rests, and before it roars again it clicks. Some of them never
## rest. Who has a chili in his belly can stand in it, and it even gives him a push.

signal burned(who: Avocado)
signal lifted

const REST := 1.7
const ROAR := 2.3
const TONGUES := 20
const ROWS := 4
const COLORS: Array[Color] = [Color(0.03, 0.12, 0.85), Color(1.15, 0.26, 0.02), Color(1.25, 0.58, 0.07), Color(1.0, 0.11, 0.01)]

var hero: Avocado
var fireproof := Callable()  ## nobody gets burned who says yes to this
var on := true
var wide := 4.7
var always := false  ## never takes a break
var offset := 0.0
var high := 0.0  ## 0..1

var _t := 0.0
var _mm: MultiMesh
var _lamp: OmniLight3D
var _click := 0.0
var _lift := 0.0
var _roared := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mi := MultiMeshInstance3D.new()
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	var box := BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	box.material = mat
	_mm.mesh = box
	_mm.instance_count = TONGUES * ROWS
	_mm.custom_aabb = AABB(Vector3(-7, -1, -7), Vector3(14, 14, 14))
	mi.multimesh = _mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.60, 0.28)
	_lamp.omni_range = 17.0
	_lamp.position.y = 3.4
	_lamp.light_volumetric_fog_energy = 0.4
	add_child(_lamp)
	_t = offset


func _process(delta: float) -> void:
	_t += delta
	var t := fmod(_t, REST + ROAR)
	var want := 0.10
	if on and always:
		want = 0.80 + 0.10 * sin(_t * 1.7)
		_click -= delta
		if _click <= 0.0:
			_click = randf_range(1.6, 2.4)
			Sfx.play_at("fire", global_position + Vector3.UP, 0.35, 0.7)
	elif on and t > REST:
		want = 1.0
		if not _roared:
			_roared = true
			Sfx.play_at("fire", global_position + Vector3.UP, 0.8, 0.8)
	elif on:
		_roared = false
		if t > REST - 0.65:  # tick, tick, tick
			_click -= delta
			want = 0.24
			if _click <= 0.0:
				_click = 0.16
				Sfx.play_at("click", global_position, 0.5, 1.7)
	else:
		want = 0.0
	high = lerpf(high, want, 1.0 - exp(-(9.0 if want > high else 5.0) * delta))
	_lamp.light_energy = (0.3 + 5.0 * high) * randf_range(0.88, 1.08) if on else 0.0
	_draw_fire()
	if hero and hero.global_position.distance_squared_to(global_position) < 90.0:
		_touch(delta)


func _draw_fire() -> void:
	var n := 0
	var s := wide / 4.7
	for i in TONGUES:
		var a := i * TAU / TONGUES
		var wild := 0.62 + 0.38 * sin(_t * (9.0 + i % 5) + i * 2.4) * sin(_t * 5.3 + i)
		var tall := (0.7 + 5.6 * high) * wild * lerpf(0.4, 1.0, s)
		for row in ROWS:
			var k := float(row) / ROWS
			var r := (3.5 + 0.5 * k * sin(_t * 7.0 + i + row) - 0.7 * k * high) * s
			var size := lerpf(0.72, 0.24, k) * lerpf(0.55, 1.0, high) * lerpf(0.4, 1.0, s)
			var at := Vector3(cos(a + 0.10 * sin(_t * 6.0 + row)) * r, 1.9 + tall * k, sin(a + 0.10 * sin(_t * 6.0 + row)) * r)
			var b := Basis(Vector3(0.6, 0.0, 0.8), _t * 5.0 + i + row).scaled(Vector3(size, size * (1.4 + high), size) * (1.0 if on else 0.001))
			_mm.set_instance_transform(n, Transform3D(b, at))
			_mm.set_instance_color(n, COLORS[0].lerp(COLORS[1], clampf(k * 3.0 * (0.3 + high), 0.0, 1.0)).lerp(COLORS[2 + i % 2], k * high))
			n += 1


func _touch(delta: float) -> void:
	_lift -= delta
	var to := hero.global_position - global_position
	var flat := Vector2(to.x, to.z).length()
	if flat > wide + 0.3 or to.y > 2.2 + 6.4 * high or high < 0.5:
		return
	if fireproof.is_valid() and bool(fireproof.call()):
		if _lift <= 0.0 and to.y < 5.5:
			_lift = 0.7
			hero.velocity.y = maxf(hero.velocity.y, 9.5)
			hero._jumps = 1
			hero.model.squash(-0.3)
			Sfx.play_at("fire", hero.global_position, 0.9, 1.3)
			lifted.emit()
		return
	if hero.take_hit(Vector3(-to.x, 0, -to.z) if flat > 0.4 else Vector3.RIGHT, 8.0, 9.0):
		hero.velocity.y = 9.0
		Sfx.play_at("sizzle", hero.global_position, 1.0)
		burned.emit(hero)
