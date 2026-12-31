class_name GlueSpot
extends Node3D
## Something is broken here. A ring shows where, and when there is enough glue in it, it holds for good.

signal filled(spot: GlueSpot)

var need := 5
var got := 0
var radius := 1.3
var blob_size := 1.0
var open := true:
	set(value):
		open = value
		visible = value

var _ring: MeshInstance3D
var _look: StandardMaterial3D
var _blobs: Array[GlueBlob] = []
var _time := 0.0


## `out` is where somebody stands who looks at it.
static func put(parent: Node, at: Vector3, out: Vector3, how_many: int, wide := 1.3) -> GlueSpot:
	var s := GlueSpot.new()
	s.need = how_many
	s.radius = wide
	parent.add_child(s)
	s.global_position = at
	s._ring.global_basis = Basis.looking_at(out, Vector3.UP if absf(out.normalized().y) < 0.9 else Vector3.RIGHT) * Basis(Vector3.RIGHT, PI * 0.5)
	return s


func _ready() -> void:
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.86
	torus.outer_radius = 1.0
	torus.rings = 28
	torus.ring_segments = 4
	_look = StandardMaterial3D.new()
	_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_look.no_depth_test = true
	_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring.mesh = torus
	_ring.material_override = _look
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_ring)


func share() -> float:
	return clampf(float(got) / need, 0.0, 1.0)


func wants(at: Vector3) -> bool:
	return open and is_visible_in_tree() and at.distance_to(global_position) < radius + 0.35


## The next one goes here: from the middle to the ring, round and round.
func next_place() -> Vector3:
	var r := radius * 0.62 * sqrt(float(got) / maxf(need, 1))
	var a := got * 2.4
	return global_position + _ring.global_basis.x.normalized() * cos(a) * r + _ring.global_basis.z.normalized() * sin(a) * r + _ring.global_basis.y.normalized() * randf_range(-0.12, 0.12)


func take(blob: GlueBlob) -> void:
	blob.forever = true
	_blobs.append(blob)
	got += 1
	_time = 0.0
	Sfx.play_at("plop", global_position, 0.5, 0.8 + 0.6 * share())
	if got >= need:
		open = false
		filled.emit(self)


## What he has put there goes where the thing goes that it holds together.
func move_with(node: Node3D) -> void:
	for b in _blobs:
		if is_instance_valid(b):
			b.reparent(node)


## It is pressed into the crack, and only a bit of green is left to see.
func settle(toward: Vector3) -> void:
	var into := global_position.direction_to(toward) * 0.8
	for b in _blobs:
		if is_instance_valid(b):
			var t := b.create_tween().set_parallel()
			t.tween_property(b, "global_position", global_position + (b.global_position - global_position) * 0.6 + into, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			t.tween_property(b._view, "scale", Vector3.ONE * 0.44, 0.35)


## It did not hold after all, or somebody has eaten it.
func clear() -> void:
	for b in _blobs:
		if is_instance_valid(b):
			b.forever = false
			b.crumble()
	_blobs.clear()
	got = 0


func _process(delta: float) -> void:
	_time += delta
	var beat := 0.5 + 0.5 * sin(_time * 5.0)
	_ring.scale = Vector3.ONE * radius * (0.86 + 0.10 * beat)
	_look.albedo_color = Color(1.0, 0.78, 0.30).lerp(Color(0.62, 0.92, 0.32), share())
	_look.albedo_color.a = 0.55 + 0.35 * beat
