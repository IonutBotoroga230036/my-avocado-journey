class_name Sledge
extends Node3D
## The worm's road is two hundred units long, it goes down all the way, and a coat is the best sledge
## there is. He can hop, and that is all. It goes where the road goes.
##
## The last bit they do together: the coat closes around him, and for a moment they are round again.

signal played(which: int)  ## a bone of the dinosaur's back, from the first to the last
signal bumped
signal over

const STEP := 0.25
const FLOOR := Underground.ROAD_WIDE - 0.12  ## from the middle of the road
const CLOSES := 193.5  ## from here on they roll
const BALL := 0.86
## How far down the road there is something to hop over.
const STONES := [24.0, 41.0, 56.5, 151.0, 166.0, 180.0]
## The song, as somebody plays it on a dinosaur. Semitones above a C.
const SONG := [-3, 2, 1, -1, -3, -6, -3, -5, -5, -1, -3, -6, -8, -10, -8, -6, -3, 2, 1, -1, -3, 2, 4, 6, 4, 2]

var hero: Avocado
var coat: Coat
var ground: Underground
var playing := false
var gone := 0.0  ## how far, in units
var fast := 3.0
var high := 0.0
var is_round := false
var length := 0.0
var at := Vector2.ZERO
var way := Vector2.RIGHT

var _up := 0.0
var _road := PackedVector2Array()
var _floor := Vector2(0, -1)  ## that way is the ground below him
var _lies := 0.0  ## 0: his head is on the left of where he goes, 1: on the right
var _roll := 0.0
var _bones := PackedFloat32Array()
var _next := 0
var _stones: Array[Dictionary] = []
var _ball: Node3D
var _spin := 0.0
var _dust := 0.0
var _noise: AudioStreamPlayer
var _shiver := 0.0
var _tumble := 0.0
var _hop := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_mode = Node.PROCESS_MODE_PAUSABLE
	var n := Underground.ROAD.size() - 1
	var last := Underground.road_at(0.0)
	_road.append(last)
	var left := STEP
	for i in range(1, n * 200 + 1):
		var p := Underground.road_at(i / 200.0)
		var d := p.distance_to(last)
		length += d
		left -= d
		if left <= 0.0:
			_road.append(p)
			left += STEP
		last = p
	_road.append(last)
	# The same places as in tools/build_soil.py, which draws its bones there.
	var spine: Array[float] = []
	var so_far := 0.0
	last = Underground.road_at(0.0)
	for i in range(1, n * 16 + 1):
		var p := Underground.road_at(i / 16.0)
		so_far += p.distance_to(last)
		last = p
		if p.x > -50.0 and p.x < 20.0 and p.y > -86.0 and p.y < -72.0:
			spine.append(so_far)
	for i in range(2, spine.size() - 1, 2):
		_bones.append(spine[i])
	for d: float in STONES:
		var stone := MeshInstance3D.new()
		stone.mesh = _stone(int(d))
		stone.material_override = VoxelBody.PROP_MATERIAL
		var p := place(d)
		stone.position = Vector3(p.x, p.y - FLOOR - 0.10, Earth.WALK + 0.15)
		stone.rotation = Vector3(0, d, 0)
		add_child(stone)
		_stones.append({"at": d, "node": stone})
	_ball = Node3D.new()
	add_child(_ball)
	var g := VoxelGrid.load_vox("res://assets/props/avocado_whole.vox")
	var v := 1.62 / g.ny
	var corner := Vector3(-g.nx * 0.5, -g.ny * 0.5, -g.nz * 0.5) * v
	var body := MeshInstance3D.new()
	body.mesh = VoxelMesher.whole_mesh(g, v, corner)
	body.material_override = VoxelBody.MATERIAL
	_ball.add_child(body)
	var label := MeshInstance3D.new()
	label.mesh = Sticker.patch(g, v, corner, Vector2(g.nx * 0.5, g.ny * 0.36), Vector2(g.nx * 0.62, g.nx * 0.42))
	var look := StandardMaterial3D.new()
	look.albedo_texture = Sticker.picture(self, Story.hero_name(), "plain")
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	look.alpha_scissor_threshold = 0.5
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.roughness = 0.5
	label.material_override = look
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ball.add_child(label)
	_ball.visible = false


static func _stone(number: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var g := VoxelGrid.create(Vector3i(13, 9, 13), PackedColorArray())
	g.palette.resize(256)
	for i in 4:
		g.palette[i + 1] = Color(Color8(150 + i * 9, 146 + i * 9, 144 + i * 8).srgb_to_linear(), 0.0)
	for z in 13:
		for y in 9:
			for x in 13:
				var p := Vector3((x - 6.0) / 6.4, (y - 1.0) / 7.2, (z - 6.0) / 6.4)
				if p.length() < 1.0 - rng.randf() * 0.10:
					g.cells[g.index(x, y, z)] = 1 + clampi(int((y / 9.0) * 3.0 + rng.randf() * 1.4), 0, 3)
	return VoxelMesher.whole_mesh(g, 0.085, Vector3(-6.5, 0, -6.5) * 0.085)


## The middle of the road, so far from where it begins.
func place(d: float) -> Vector2:
	var k := clampf(d / STEP, 0.0, _road.size() - 1.001)
	var i := int(k)
	return _road[i].lerp(_road[i + 1], k - i)


func heading(d: float) -> Vector2:
	var w := place(d + 0.5) - place(d - 0.5)
	return w.normalized() if w.length() > 0.001 else Vector2.RIGHT


func go() -> void:
	playing = true
	gone = 1.2
	fast = 3.0
	high = 0.0
	is_round = false
	_next = 0
	_noise = AudioStreamPlayer.new()
	_noise.stream = Sfx._looping("rolling")
	_noise.bus = "Effects"
	_noise.volume_db = -40.0
	add_child(_noise)
	_noise.play()
	hero.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_draw(0.0)


## Whoever watches this from outside takes over again.
func stop() -> void:
	playing = false
	if _noise:
		_noise.queue_free()
		_noise = null
	_ball.visible = false
	hero.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	hero.model.pose.tuck = 0.0
	hero.model.panic = false
	hero.model.visible = true
	coat.visible = true


func ball() -> Node3D:
	return _ball


func _process(delta: float) -> void:
	if not playing:
		return
	way = heading(gone)
	fast += (-way.y * 18.0 + 4.0 - fast * 0.62) * delta
	var on_bones := not _bones.is_empty() and gone > _bones[0] - 3.0 and gone < _bones[-1] + 1.0
	fast = clampf(fast, 5.0, 11.0 if on_bones else 22.0) if fast < 24.0 else 24.0
	gone = minf(gone + fast * delta, length)
	_hop -= delta
	if Input.is_action_just_pressed("jump"):
		_hop = 0.16
	if _hop > 0.0 and high <= 0.0 and not is_round:
		_hop = 0.0
		_up = 9.0
		high = 0.01
		Sfx.play("jump", 0.6, 0.9)
		Stats.add("jumps")
	if high > 0.0:
		high += _up * delta
		_up -= 27.0 * delta
		if high <= 0.0:
			high = 0.0
			_shiver = 0.5
			Sfx.play_at("land", hero.global_position, 0.5, 0.8)
			_crumbs(5)
	for s: Dictionary in _stones:
		if not s.has("done") and gone > float(s.at) - 0.6:
			s.done = true
			if high > 0.35:
				over.emit()
				fast += 3.0
				Sfx.play("ding", 0.5, 1.0 + 0.06 * _stones.find(s))
			elif not is_round:
				bumped.emit()
				fast *= 0.62
				_up = 6.5
				high = 0.01
				_tumble = 1.0
				Sfx.play("clunk", 0.8)
				hero.model.set_mood(HeroModel.Mood.HURT, 0.5)
				get_tree().call_group("camera_shaker", "shake", 0.35)
				var n: Node3D = s.node
				create_tween().tween_property(n, "rotation:z", n.rotation.z - 1.4 * signf(way.x), 0.3)
	while _next < _bones.size() and gone > _bones[_next]:
		if high < 0.25:
			Sfx.play("toy_note", 0.75, pow(2.0, SONG[_next % SONG.size()] / 12.0))
			_shiver = 0.34
			Debris.puff(Vector3(at.x, at.y, Earth.WALK + 0.6), Color("e8e0c4"), 2, 0.09, 2.6, Vector3.UP * 3.0)
		played.emit(_next)
		_next += 1
	if not is_round and gone > CLOSES:
		_close()
	_draw(delta)
	_dust -= delta * fast
	if _dust < 0.0 and high <= 0.0:
		_dust = 2.2
		_crumbs(2)
	if _noise:
		_noise.volume_db = lerpf(_noise.volume_db, linear_to_db(clampf(fast / 34.0, 0.02, 0.6)) if high <= 0.0 else -42.0, 1.0 - exp(-14.0 * delta))
		_noise.pitch_scale = clampf(0.6 + fast / 26.0, 0.5, 1.6)


func _crumbs(many: int) -> void:
	var under := at + _floor * 0.3
	Debris.puff(Vector3(under.x, under.y, Earth.WALK + 0.5), ground.earth.color_at(under + _floor), many, 0.13, 2.6, Vector3(-way.x * 4.0, 3.0, 1.0))


func _close() -> void:
	is_round = true
	high = 0.0
	Sfx.play("clap", 0.9, 0.9)
	Sfx.play("pop", 0.7, 0.8)
	hero.model.visible = false
	coat.visible = false
	_ball.visible = true
	_spin = 0.0


## Where he is in the pipe. When the road turns back, the floor falls away below him and he goes up the
## wall on the other side, once around himself, and then that is the floor.
func _draw(delta: float) -> void:
	way = heading(gone)
	var ahead := heading(gone + 2.6)
	if absf(ahead.x) > 0.15:
		_lies = 0.0 if ahead.x > 0.0 else 1.0
	_roll = move_toward(_roll, _lies, delta * 4.0) if delta > 0.0 else _lies
	_shiver = maxf(_shiver - delta * 2.4, 0.0)
	_tumble = maxf(_tumble - delta * 1.7, 0.0)
	var left := Vector2(-way.y, way.x)
	var k := cos(PI * _roll)
	_floor = -left * k
	at = place(gone) + _floor * ((FLOOR if not is_round else FLOOR - BALL + 0.30) - high)
	if is_round:
		_spin -= fast * delta / BALL * (1.0 if way.x > -0.02 else -1.0)
		_ball.position = Vector3(at.x, at.y, Earth.WALK + 0.2)
		_ball.basis = Basis(Vector3.BACK, _spin) * Basis(Vector3.UP, 0.5)
		hero.global_position = _ball.position - Vector3.UP * 0.8
		hero.velocity = Vector3.ZERO
		return
	var f := Vector3(way.x, way.y, 0)
	var u := (Vector3(left.x, left.y, 0) * k + Vector3.BACK * sin(PI * _roll)).normalized()
	var t := Time.get_ticks_msec() * 0.001
	var rock := 0.05 * sin(t * 11.0) + _shiver * 0.16 * sin(t * 50.0) + _tumble * 0.7 * sin(_tumble * 7.0)
	if high > 0.0:
		rock += clampf(_up, -9.0, 9.0) * 0.03
	var axis := f.cross(u).normalized()
	f = f.rotated(axis, rock)
	u = u.rotated(axis, rock)
	var y := -f
	var open := (u * cos(0.42) + Vector3.BACK * sin(0.42)).slide(y).normalized()  # a bit to us
	coat.global_transform = Transform3D(Basis(y.cross(open), y, open), Vector3(at.x, at.y, Earth.WALK + 0.30) + u * 0.30)
	# He sits in it, with his feet first, and leans back.
	var m := hero.model
	hero.velocity = Vector3.ZERO
	hero.global_position = Vector3(at.x, at.y, Earth.WALK + 0.40) + u * 0.10 - f * 0.35
	var face := (f * cos(0.62) + Vector3.BACK * sin(0.62)).slide(u).normalized()
	m.global_basis = Basis(face.cross(u), u, -face) * Basis(Vector3.RIGHT, 0.34 + clampf(fast * 0.010, 0.0, 0.22))
	m.pose.tuck = 0.85
	m.panic = fast > 14.5 or high > 0.2
	m.move(0.0, true)
