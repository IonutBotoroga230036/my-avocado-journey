class_name Bow
extends Node3D
## The wishbone bow. It shoots a toothpick with kitchen twine on it.
##
## Two buttons, two directions:
##   take me there  he flies to whatever he hits
##   come here      it comes to him; from anything fixed it rips out a chunk
## Toothpicks do not stick in metal or glass furniture.
##
## Hold the button to fly. Tap it to just leave a bit of string dangling there, which is
## more than any cat can resist.

signal hooked(what: Node, kind: String)
signal empty  ## he wanted to shoot, but has no toothpicks

enum State { IDLE, FLYING, HOOKED, PULLING }

const MASK := 0b11011  # room, props, cat, seed

@export var reach := 28.0
@export var arrow_speed := 120.0
@export var reel_speed := 14.0
@export var reel_start := 0.35  ## seconds until it pulls at full speed
@export_group("Limits")
@export var toothpicks := 2  ## shots before he needs solid ground again
@export var grow_back := 1.8  ## seconds of standing to get one back
@export var hold_time := 3.0  ## how long a toothpick in a ceiling carries him
@export var rip_size := 0.85  ## radius of the chunk that "come here" pulls out

var hero: Avocado
var state := State.IDLE
var left := 2.0  ## toothpicks he has right now
var pulling := false  ## false: take me there, true: come here
var kind := ""  ## what is on the other end: "go", "pull", "rip", "cat", "seed", "metal"
var anchor := Vector3.ZERO
var length := 0.0
var target_at := Vector3.ZERO  ## where exactly the toothpick would land
var target := ""  ## what "take me there" would do right now, "" when nothing is in reach, "metal" when it bounces off
var target_pull := ""  ## the same for "come here"

var _body: Node3D
var _local := Vector3.ZERO
var _normal := Vector3.UP
var _tip := Vector3.ZERO
var _time := 0.0
var _stuck := 0.0
var _closest := INF
var _shortest := 0.6  ## how far it reels in
var _ledge := Vector3.INF  ## the edge just above the toothpick, if he can stand there
var _hangs := false  ## stuck in a ceiling: he dangles from it instead of flying up to it
var _start := Vector3.ZERO
var _look := 0
var _arrow: MeshInstance3D
var _twine: MeshInstance3D


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_arrow = MeshInstance3D.new()
	_arrow.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/arrow.vox"), 0.055)
	_arrow.material_override = VoxelBody.MATERIAL
	_arrow.visible = false
	add_child(_arrow)
	_twine = MeshInstance3D.new()
	_twine.mesh = ImmediateMesh.new()
	_twine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_twine.material_override = twine_material()
	add_child(_twine)
	left = toothpicks


static func twine_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func is_busy() -> bool:
	return state != State.IDLE


func is_hanging() -> bool:
	return state == State.HOOKED


## Looks along the crosshair. A near miss still counts, so edges are easy to hit.
func look() -> Dictionary:
	var from := hand()
	var aim := hero.camera_rig.aim_point([hero.get_rid()], MASK)
	var space := get_world_3d().direct_space_state
	var dir := from.direction_to(aim)
	var ray := PhysicsRayQueryParameters3D.create(from, from + dir * reach, MASK, [hero.get_rid()])
	var hit := space.intersect_ray(ray)
	if hit.is_empty():
		var q := PhysicsShapeQueryParameters3D.new()
		var ball := SphereShape3D.new()
		ball.radius = 0.8
		q.shape = ball
		q.exclude = [hero.get_rid()]
		q.collision_mask = MASK
		q.transform = Transform3D(Basis.IDENTITY, from + dir * 1.2)
		q.motion = dir * (reach - 1.2)
		var share := space.cast_motion(q)
		if share[1] >= 1.0:
			return {}
		q.transform.origin += q.motion * share[1]
		q.motion = Vector3.ZERO
		var rest := space.get_rest_info(q)
		if rest.is_empty():
			return {}
		hit = {"position": rest.point, "normal": rest.normal, "collider": instance_from_id(rest.collider_id)}
	return hit


func _kind_of(what: Object, pull: bool) -> String:
	if what is Seed:
		return "seed"
	if what is Cat:
		return "cat"
	var b := what as VoxelBody
	if b == null:
		return "metal" if pull else "go"
	if b.anchor == VoxelBody.Anchor.LOOSE and not b.freeze:
		return "pull" if pull else "go"
	if b.slick or b.kind in ["metal", "glass"]:
		return "metal"
	return "rip" if pull else "go"


func hand() -> Vector3:
	return hero.global_position + Vector3.UP * 1.15 + hero.facing() * 0.45


## Where the string starts on screen. Through his own eyes that is the bow in front of him.
func string_from(otherwise: Vector3) -> Vector3:
	var eye := hero.camera_rig
	return eye.hands.bow_point() if eye.is_inside() and eye.hands.holds_bow() else otherwise


func fire(pull: bool) -> void:
	if left < 1.0:
		empty.emit()
		Sfx.play("tink", 0.5, 0.7)
		return
	left -= 1.0
	pulling = pull
	var hit := look()
	_tip = hand()
	_time = 0.0
	_stuck = 0.0
	_start = hero.global_position
	state = State.FLYING
	Stats.add("strings")
	Sfx.play("twang", 0.8)
	hero.model.shoot()
	if hit.is_empty():
		kind = "miss"
		_body = null
		anchor = hand() + hand().direction_to(hero.camera_rig.aim_point([hero.get_rid()], MASK)) * reach
		return
	kind = _kind_of(hit.collider, pull)
	_body = hit.collider as Node3D
	_normal = hit.normal
	anchor = hit.position
	_local = _body.global_transform.affine_inverse() * anchor if _body else anchor


func let_go(leave_string := true) -> void:
	if state == State.HOOKED:
		Stats.add("flown", hero.global_position.distance_to(_start) / HeroModel.HEIGHT)
		if leave_string:
			StringEnd.leave(hero.get_parent(), anchor, _normal, _body, hero.global_position)
	state = State.IDLE
	Sfx.reel(false)


## Called by the avocado every physics tick, before he moves.
func step(delta: float) -> void:
	_time += delta
	_look += 1
	if _look % 4 == 0 and state == State.IDLE:
		var seen := look()
		target = "" if seen.is_empty() else _kind_of(seen.collider, false)
		target_pull = "" if seen.is_empty() else _kind_of(seen.collider, true)
		target_at = Vector3.ZERO if seen.is_empty() else seen.position
	if state == State.IDLE:
		if hero.is_on_floor():
			left = minf(left + delta / grow_back, toothpicks)
		return
	if kind != "miss":
		if not is_instance_valid(_body) or _body.is_queued_for_deletion():
			let_go(false)
			return
		anchor = _body.global_transform * _local
	match state:
		State.FLYING:
			_tip = _tip.move_toward(anchor, arrow_speed * delta)
			if _tip.distance_to(anchor) < 0.05:
				_arrive()
		State.PULLING:
			if _time > 0.3:
				let_go(false)
		State.HOOKED:
			_pull(delta)


func _arrive() -> void:
	_time = 0.0
	match kind:
		"miss":
			let_go(false)
			return
		"metal":
			Sfx.play_at("tink", anchor, 0.9)
			Debris.puff(anchor, Color("e8dcc0"), 3, 0.06, 3.0)
			let_go(false)
			return
		"seed":
			(_body as Seed).hop_to(hero)
			state = State.PULLING
		"pull":
			var b := _body as VoxelBody
			b.yank(hand())
			state = State.PULLING
		"rip":
			var way := anchor.direction_to(hand())
			var b := _body as VoxelBody
			b.carve(anchor - _normal * 0.2, rip_size, way * 9.0 + Vector3.UP * 2.0)
			Sfx.play_at(b.kind, anchor, 0.8)
			get_tree().call_group("camera_shaker", "shake", 0.15)
			b.yanked.emit()
			state = State.PULLING
		"cat":  # it swats the toothpick away and looks very interested
			(_body as Cat).distract(anchor)
			let_go(false)
			return
		_:
			state = State.HOOKED
			length = hand().distance_to(anchor)
			_closest = INF
			_ledge = Vector3.INF if _normal.y > 0.65 else hero.ledge_above(anchor, _into())
			if _normal.y < -0.5 and not hero.is_free_above(anchor - _into() * 1.3, 3.0):
				_ledge = Vector3.INF  # the middle of a ceiling, not the underside of an edge
			_hangs = _normal.y < -0.5 and _ledge == Vector3.INF
			_shortest = clampf(length * 0.6, 1.7, 6.0) if _hangs else 0.6
	Sfx.play_at("stick", anchor, 0.9)
	hooked.emit(_body, kind)


## Flat direction from him into the thing the toothpick is in.
func _into() -> Vector3:
	var flat := -Vector3(_normal.x, 0, _normal.z)
	if flat.length() < 0.3:
		flat = anchor - hero.global_position
		flat.y = 0.0
	return flat.normalized()


func _pull(delta: float) -> void:
	var chest := hero.global_position + Vector3.UP * 1.0
	var to := anchor - chest
	var gap := to.length()
	if _body is VoxelBody and (_body as VoxelBody).is_empty_at(anchor - _normal * 0.1):
		let_go(false)  # someone shot away the bit it was stuck in
		return
	var speed := reel_speed * lerpf(0.3, 1.0, smoothstep(0.0, reel_start, _time))
	length = maxf(length - speed * delta, _shortest)
	var dir := to / maxf(gap, 0.01)
	if gap > length:
		var need := minf((gap - length) / delta, speed * 1.15)
		var now := hero.velocity.dot(dir)
		if now < need:
			hero.velocity += dir * (need - now)
	if not _hangs:  # a straight flight instead of a sagging one
		var along := dir * hero.velocity.dot(dir)
		hero.velocity = along + (hero.velocity - along) * exp(-9.0 * delta)
	Sfx.reel(length > _shortest)
	if _hangs:  # swing, jump off or let go. A toothpick does not hold forever.
		if _time > hold_time:
			Sfx.play_at("stick", anchor, 0.9, 0.7)
			Debris.puff(anchor, Color("e8dcc0"), 6, 0.06, 2.0)
			let_go(false)
		return
	_stuck = 0.0 if gap < _closest - delta * 2.0 else _stuck + delta
	_closest = minf(_closest, gap)
	if gap > 1.6 and _stuck < 0.2:
		return
	if _body is RigidBody3D and not (_body as RigidBody3D).freeze:
		_ledge = hero.ledge_above(anchor, _into())  # it may have moved
	if _ledge != Vector3.INF and hero.global_position.distance_to(_ledge) < 5.6 and hero.climb_to(_ledge, _into()):
		let_go()
	elif hero.try_climb(_into()):
		let_go()
	elif gap < 1.6 or _stuck > 0.6:
		let_go()
		hero.hop_up(_into())


func _process(_delta: float) -> void:
	var im: ImmediateMesh = _twine.mesh
	im.clear_surfaces()
	_arrow.visible = state != State.IDLE
	if state == State.IDLE:
		return
	var end := _tip if state == State.FLYING else anchor
	var from := string_from(hero.get_global_transform_interpolated().origin + Vector3.UP * 1.25 + hero.facing() * 0.5)
	var along := from.direction_to(end)
	if along.length() < 0.5:
		return
	_arrow.global_position = end - along * 0.25
	_arrow.look_at(end + along, Vector3.UP if absf(along.y) < 0.95 else Vector3.RIGHT)
	var slack := 0.10 if state == State.FLYING else (0.03 if gap_open() else 0.0)
	if state == State.HOOKED and _hangs and _time > hold_time - 1.0:
		end += Vector3(sin(_time * 70.0), 0, cos(_time * 61.0)) * 0.05  # about to slip
	draw_twine(im, from, end - along * 0.5, slack * from.distance_to(end), get_viewport().get_camera_3d())


func gap_open() -> bool:
	return hand().distance_to(anchor) < length - 0.3


## Red and white butcher's twine as a camera-facing ribbon.
static func draw_twine(im: ImmediateMesh, from: Vector3, to: Vector3, sag: float, cam: Camera3D, width := 0.045) -> void:
	if cam == null:
		return
	var steps := clampi(ceili(from.distance_to(to) / 0.28), 4, 110)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := from
	for i in range(1, steps + 1):
		var k := float(i) / steps
		var p := from.lerp(to, k) + Vector3.DOWN * sag * 4.0 * k * (1.0 - k)
		var near := clampf(p.distance_to(cam.global_position) / 2.5, 0.05, 1.0)  # right in front of his eyes it is thin
		var side := (p - last).cross(cam.global_position - p).normalized() * width * near
		im.surface_set_color(Color(0.80, 0.13, 0.12) if i % 2 == 0 else Color(0.97, 0.94, 0.86))
		for corner: Vector3 in [last - side, last + side, p + side, last - side, p + side, p - side]:
			im.surface_add_vertex(corner)
		last = p
	im.surface_end()
