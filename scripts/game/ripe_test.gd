class_name RipeTest
extends SubViewport
## The picture on the loading screen. He stands on a board, and somebody wants to know whether he is
## ripe. Everybody who ever bought an avocado knows how this goes: not yet, not yet, not yet, NOW,
## too late.
##
## In every chapter somebody else comes to poke him, with another question. The jump key makes him
## hop, and then the finger misses. A quick one has no show at all: he runs, and that is it.

## Who comes, what he hears, and what is written along the bar: before, the moment, after.
const SHOWS := {
	1: {"by": "mom", "ask": ["Not yet.", "Not yet.", "Still not.", "Nope."], "now": "NOW!", "late": "Too late.", "marks": ["NOT YET", "NOW", "TOO LATE"], "tone": Color("e9b949")},
	2: {"by": "cat", "ask": ["Not a mouse.", "Not a mouse.", "Still no mouse.", "Hm."], "now": "MOUSE!", "late": "Oh. Fruit.", "marks": ["FRUIT", "MOUSE", "FRUIT"], "tone": Color("7f9ed1")},
	3: {"by": "kid", "ask": ["Are we there yet?", "And now?", "And now?", "Now?"], "now": "We're there!", "late": "Can we go home?", "marks": ["NOT YET", "THERE", "HOME"], "tone": Color("ee9a8a")},
	4: {"by": "other", "ask": ["Psst.", "Psst.", "Psst!", "Hey."], "now": "WHAT?!", "late": "Nothing.", "marks": ["ASLEEP", "AWAKE", "ANNOYED"], "tone": Color("b9a0d6")},
	5: {"by": "mom", "ask": ["Tomorrow.", "Tomorrow.", "Maybe tomorrow.", "Tomorrow."], "now": "TODAY!", "late": "Dinner.", "marks": ["TOMORROW", "TODAY", "DINNER"], "tone": Color("e2814f")},
}
const PLAIN := {"by": "", "ask": [], "now": "", "late": "", "marks": [], "tone": Color("a9c25d")}
const NOW_FROM := 0.800  ## this is how long an avocado is ripe
const NOW_TO := 0.812
const FAR := 5.4  ## where a hand waits, out of the picture
const GRAVITY := 17.0

signal finished

var who := 1
var quick := false
var share := 0.0  ## how much of the next room is ready
var is_ready := false  ## all of it

var _show := {}
var _he: HeroModel
var _board: Node3D
var _arm: Node3D  ## its origin is the tip of the finger, the rest of it is to the right
var _other: HeroModel
var _his_board: Node3D
var _grab: Node3D
var _tip := FAR
var _paper: Control
var _icon: ImageTexture
var _words := ""
var _words_age := 9.0
var _words_color := Ui.PAPER
var _shown := 0.0
var _brown := 0.0
var _time := 0.0
var _up := 0.0  ## how high he is in the air...
var _speed := 0.0
var _lean := 0.0  ## ...and how far he was pushed
var _still := false  ## he saw it coming
var _taken := false


func _init(whose := 1, in_a_hurry := false) -> void:
	who = whose
	quick = in_a_hurry or not SHOWS.has(whose)
	_show = PLAIN if quick else SHOWS[whose]


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF  # everything in here moves with every picture
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_set_the_stage()
	_he = HeroModel.new()
	add_child(_he)
	_he.rotation.y = PI
	_he.move(0.0, true)
	match _show.by:
		"mom": _arm = _hand("mom", 1.0, "jumper")
		"kid": _arm = _hand("kid", 0.74, "school")
		"cat": _arm = _paw()
		"other": _wake_the_other()
	if _arm:
		add_child(_arm)
		_arm.position = Vector3(FAR, 0.95, 0.12)
	_paper = Control.new()
	_paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_paper.draw.connect(_draw_all)
	add_child(_paper)


func _set_the_stage() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = _show.tone
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.90, 1.0)
	env.ambient_light_energy = 0.50
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.95, -0.55, 0)
	sun.light_color = Color(1.0, 0.95, 0.84)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 24.0
	add_child(sun)
	var eye := Camera3D.new()
	eye.fov = 30.0
	add_child(eye)
	eye.look_at_from_position(Vector3(0, 1.95, 8.5), Vector3(0, 1.02, 0))
	# Rays behind him, like on a crate of fruit.
	var rays := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(60, 24)
	rays.mesh = sheet
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/rays.gdshader")
	paint.set_shader_parameter("one", _show.tone)
	paint.set_shader_parameter("two", (_show.tone as Color).lightened(0.20))
	rays.material_override = paint
	rays.position = Vector3(0, 0.4, -12)
	add_child(rays)
	_board = _round_board(28 if _show.by == "other" else 38)
	add_child(_board)


## Freshly washed.
func _round_board(wide: int) -> MeshInstance3D:
	var g := VoxelGrid.create(Vector3i(wide, 5, wide), VoxelGrid.make_palette({1: Color("c98f55"), 2: Color("b97c45"), 3: Color("8d5a30"), 4: Color("dba86c")}))
	for z in wide:
		for x in wide:
			var far := Vector2(x - wide * 0.5 + 0.5, z - wide * 0.5 + 0.5).length()
			for y in 5:
				if far < wide * 0.5 - (0.8 if y in [0, 4] else 0.0):
					g.cells[g.index(x, y, z)] = 3 if far > wide * 0.5 - 2.6 and y == 4 else (4 if (x + 3) % 11 < 1 else (1 if hash(Vector2i((x + 3) / 11, z / 14)) % 2 else 2))
	var board := MeshInstance3D.new()
	board.mesh = VoxelMesher.whole_mesh(g, 0.09, Vector3(-wide * 0.5, -5, -wide * 0.5) * 0.09)
	board.material_override = VoxelBody.PROP_MATERIAL
	return board


## Mom's or the kid's, with one finger out.
func _hand(whose: String, big: float, outfit: String) -> Node3D:
	var arm := Node3D.new()
	var limb := Node3D.new()  # these models hang down, here they come from the right
	limb.basis = Basis(Vector3.FORWARD, Vector3.RIGHT, Vector3.DOWN).scaled(Vector3.ONE * big)
	limb.rotation.z += 0.16
	arm.add_child(limb)
	var hand := VoxelGrid.load_vox("res://assets/%s/hand_point.vox" % whose).mirrored()
	_piece(limb, hand, Mom.HAND, Vector3(hand.nx - 12.5, 0, 4.0), Vector3.ZERO, hand.palette)
	var sleeve := VoxelGrid.load_vox("res://assets/mom/forearm.vox")
	_piece(limb, sleeve, Mom.BODY * 0.92, Vector3(6, 0, 6), Vector3((hand.nx - 7.5 - 12.5 + 7.5) * 0.0 + 0.45, 2.75, -0.05), Mom.dyed(sleeve.palette, outfit))
	return arm


func _paw() -> Node3D:
	var arm := Node3D.new()
	var limb := Node3D.new()
	limb.basis = Basis(Vector3.FORWARD, Vector3.RIGHT, Vector3.DOWN).scaled(Vector3.ONE * 1.75)
	arm.add_child(limb)
	var pal := CatRig.fur()
	for part: Array in [["fleg_lo", 1.0], ["fleg_up", 2.0]]:
		var g := VoxelGrid.load_vox("res://assets/cat/%s.vox" % part[0])
		_piece(limb, g, CatRig.VOXEL, -(CatRig.PIVOTS[part[0]] as Vector3) / CatRig.VOXEL, Vector3(0, part[1], 0), pal, CatRig.MATERIAL)
	return arm


func _piece(parent: Node3D, g: VoxelGrid, voxel: float, middle: Vector3, at: Vector3, pal: PackedColorArray, look: Material = VoxelBody.PROP_MATERIAL) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(g, voxel, -middle * voxel, pal)
	mi.material_override = look
	mi.position = at
	parent.add_child(mi)


## The one that takes. It hangs from above, and he fits into it.
func _claw() -> Node3D:
	var arm := Node3D.new()
	var hand := VoxelGrid.load_vox("res://assets/mom/hand_hold.vox")
	_piece(arm, hand, Mom.HAND, Vector3(9.4, 7.0, 9.5), Vector3.ZERO, hand.palette)
	var sleeve := VoxelGrid.load_vox("res://assets/mom/forearm.vox")
	_piece(arm, sleeve, Mom.BODY, Vector3(6, 0, 6), Vector3(-0.18, 2.0, -0.72), sleeve.palette)
	return arm


## The other half has a spoon, and nothing better to do. He comes on a board of his own.
func _wake_the_other() -> void:
	_his_board = _round_board(20)
	add_child(_his_board)
	_other = HeroModel.new()
	_other.is_the_other = true
	_other.spooned = true
	add_child(_other)
	_other.dress_as_the_other()
	_other.spoon_in_hand = true
	_other.rotation.y = PI * 0.5 + 0.30
	_he.calm = 1.0


# --- what happens ---------------------------------------------------------------------------------

func play() -> void:
	if quick:
		while not is_ready:
			await get_tree().process_frame
		finished.emit()
		return
	await _wait(0.25)
	var asked := 0
	while asked < 2 or not is_ready:
		await _poke(_show.ask[mini(asked, 3)] if asked < 4 else _show.ask[1 + asked % 3], asked)
		asked += 1
		await _wait(0.22)
	await _the_moment()
	finished.emit()


func _wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		await get_tree().process_frame
		left -= minf(get_process_delta_time(), 0.05)  # one long frame does not eat a whole pause


## A finger comes in from the right.
func _poke(words: String, which: int) -> void:
	await _reach(1.25, 0.26, Tween.EASE_OUT)
	await _wait(0.08)
	for again in 2 if _show.by == "cat" else 1:
		await _reach(0.34, 0.07, Tween.EASE_IN)
		if _up > 0.45:
			Sfx.play("whoosh", 0.4, 1.3)
			_he.set_mood(HeroModel.Mood.HAPPY)
		else:
			_touch(0.30 + 0.03 * which)
			if again == 0:
				_shout(words)
		await _wait(0.12)
		await _reach(0.85, 0.09, Tween.EASE_OUT)
	await _reach(FAR, 0.34, Tween.EASE_IN)


func _touch(how_much: float) -> void:
	_he.squash(how_much)
	_he.set_mood(HeroModel.Mood.HURT, 0.34)
	_lean = 0.42
	Sfx.play("squish", 0.5, randf_range(1.0, 1.25))


func _reach(to: float, seconds: float, how: Tween.EaseType) -> void:
	var from := _tip
	var t := 0.0
	while t < 1.0:
		await get_tree().process_frame
		t = minf(t + minf(get_process_delta_time(), 0.05) / seconds, 1.0)
		var k := t * t * t if how == Tween.EASE_IN else 1.0 - pow(1.0 - t, 3.0)
		_tip = lerpf(from, to, k)


## The only moment that counts, and of course nobody is there. The next room appears behind the
## curtain right now, so everything holds its breath.
func _the_moment() -> void:
	_shown = (NOW_FROM + NOW_TO) * 0.5
	_still = true
	_shout(_show.now, Color("fff3a8"))
	Sfx.play("ding", 0.8, 1.1)
	_he.calm = 0.0
	_he.set_mood(HeroModel.Mood.WORRIED if who in [4, 5] else HeroModel.Mood.HAPPY)
	_he.squash(-0.3)
	await _wait(0.55)
	_still = false
	if who == 5:
		await _taken_away()
		return
	await _reach(1.0, 0.24, Tween.EASE_OUT)
	await _reach(0.30, 0.07, Tween.EASE_IN)
	_brown = 0.62
	_touch(0.42)
	_shout(_show.late, Color("e0b184"))
	await _wait(0.2)
	await _reach(FAR, 0.4, Tween.EASE_IN)
	_he.calm = 0.62  # he has no words for this either
	await _wait(0.45)


## Today is the day.
func _taken_away() -> void:
	_grab = _claw()
	add_child(_grab)
	_tip = 6.0
	Sfx.play("whoosh", 0.7, 0.8)
	await _reach(0.0, 0.32, Tween.EASE_IN)
	_he.panic = true
	_he.squash(0.34)
	_taken = true
	_shout(_show.late, Color("e0b184"))
	Sfx.play("catch", 0.8)
	await _wait(0.42)
	Sfx.play("whoosh", 0.7, 1.1)
	await _reach(6.0, 0.50, Tween.EASE_IN)


func _shout(words: String, color := Ui.PAPER) -> void:
	if words == "":
		return
	_words = tr(words)
	_words_age = 0.0
	_words_color = color


func hop() -> void:
	if _up <= 0.0 and not _taken:
		_speed = 5.5
		_he.squash(-0.24)
		Sfx.play("jump", 0.4, 1.15)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_time += delta
	_words_age += delta
	if _speed != 0.0 or _up > 0.0:
		_up += _speed * delta
		_speed -= GRAVITY * delta
		if _up <= 0.0:
			_up = 0.0
			_speed = 0.0
			_he.squash(0.26)
			Sfx.play("land", 0.35)
	_lean = lerpf(_lean, 0.0, 1.0 - exp(-7.0 * delta))
	_he.position = Vector3(-_lean * 0.7, _up, 0)
	_he.rotation = Vector3(0, PI - 0.28 * clampf((FAR - _tip) / 3.0, 0.0, 1.0), _lean * 0.5)
	if quick:
		_he.move(6.0 if _up <= 0.0 else 0.0, _up <= 0.0)
		_he.rotation.y = PI * 0.5 + 0.25  # to the left, on a board that turns
		_board.rotation.y -= delta * 2.6
	else:
		_he.move(0.0, _up <= 0.0)
	if _grab:
		_grab.position = Vector3(0, 0.86 + _tip, -0.05)
		_grab.rotation.z = 0.05 * sin(_time * 9.0) if _taken else 0.0
		if _taken:
			_he.position.y = _tip
			_he.move(0.0, false)
	elif _arm:
		_arm.position = Vector3(_tip + 0.10, 0.93 + 0.03 * sin(_time * 3.0), 0.10)
	if _other:
		_move_the_other()
	_he.set_brown(_brown)
	var over := _brown > 0.0 or _taken
	var goal := 0.93 if over else (_shown if _still else NOW_FROM * 0.97 * clampf(share, 0.0, 1.0))
	_shown = lerpf(_shown, goal, 1.0 - exp(-(7.0 if over else 3.2) * delta))
	_paper.queue_redraw()


## Slides in, pokes with the spoon, and slides out again as if nothing had happened.
func _move_the_other() -> void:
	var out := clampf((1.25 - _tip) / 0.95, 0.0, 1.0)
	_other.position = Vector3(2.32 + maxf(_tip - 1.0, 0.0) * 0.75 - out * 0.16, 0, 0.15)
	_his_board.position = Vector3(_other.position.x + 0.1 + out * 0.16, 0, 0.15)
	_other.move(0.0, true)
	_other.rotation.z = -0.10 * out
	_other.pose.point[0] = Vector3(0, lerpf(0.1, -0.45, out), -1.0)
	_other.point_spoon(Vector3(0, lerpf(1.2, -0.10, out), -1.0))


# --- the bar and the words ------------------------------------------------------------------------

func _draw_all() -> void:
	var s := _paper.size
	if not quick:
		_draw_bar(s)
	if _words_age < 1.15 or (_words_age < 9.0 and _brown > 0.0):
		var pop := 1.0 + 0.35 * maxf(0.0, 1.0 - _words_age * 7.0)
		var a := clampf((1.15 - _words_age) * 5.0, 0.0, 1.0) if _brown <= 0.0 else 1.0
		var tall := Ui.fit(Ui.BOLD, _words, 96, s.x * 0.8)
		var wide := Ui.BOLD.get_string_size(_words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
		_paper.draw_set_transform(Vector2(s.x * 0.5, s.y * 0.125), -0.03 + 0.02 * sin(_time * 3.0), Vector2.ONE * pop)
		_paper.draw_string_outline(Ui.BOLD, Vector2(-wide * 0.5, tall * 0.33), _words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, 26, Color(Ui.INK, a))
		_paper.draw_string(Ui.BOLD, Vector2(-wide * 0.5, tall * 0.33), _words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, Color(_words_color, a))
		_paper.draw_set_transform(Vector2.ZERO)
	var key := Prompt.cut("{jump}")
	var push := maxf(sin(_time * 4.0), 0.0)
	Prompt.draw(_paper, key, Vector2(s.x - 44.0 - Prompt.width(key, 0.7), s.y - 54.0), 0.7, 0.8, push if _up <= 0.0 else 1.0)


## Long green, a sliver of NOW, and then brown. That is the whole joke.
func _draw_bar(s: Vector2) -> void:
	var r := Rect2(s.x * 0.24, s.y * 0.878, s.x * 0.52, 30.0)
	_paper.draw_rect(r.grow(7.0), Ui.INK)
	const STEPS := 40
	for i in STEPS:
		var k := (i + 0.5) / STEPS
		var c := Color("4f7d2c").lerp(Color("a9cf4f"), k / NOW_FROM) if k < NOW_FROM else Color("8a5a32").lerp(Color("4d2f1b"), (k - NOW_TO) / (1.0 - NOW_TO))
		_paper.draw_rect(Rect2(r.position.x + r.size.x * i / STEPS, r.position.y, r.size.x / STEPS + 1.0, r.size.y), c)
	_paper.draw_rect(Rect2(r.position, Vector2(r.size.x, 8.0)), Color(1, 1, 1, 0.18))
	var now := Rect2(r.position.x + r.size.x * NOW_FROM, r.position.y - 13.0, maxf(r.size.x * (NOW_TO - NOW_FROM), 7.0), r.size.y + 13.0)
	_paper.draw_rect(now.grow(3.0), Ui.INK)
	_paper.draw_rect(now, Color("ffe35a") if not _still or fmod(_time, 0.16) < 0.08 else Color.WHITE)
	var marks: Array = _show.marks
	var foot := r.end.y + 38.0
	_mark(tr(marks[0]), r.position.x + r.size.x * NOW_FROM * 0.5, foot, Color("dff0b0"), r.size.x * 0.6)
	_mark(tr(marks[1]), now.get_center().x, r.position.y - 26.0, Color("ffe35a"), r.size.x * 0.4)
	_mark(tr(marks[2]), r.position.x + r.size.x * (NOW_TO + 1.0) * 0.5, foot, Color("e0b184"), r.size.x * 0.34)
	if _icon == null:
		_icon = Hud.portrait()
	var at := Vector2(r.position.x + r.size.x * _shown, r.get_center().y)
	var dims := _icon.get_size() * (76.0 / _icon.get_height())
	_paper.draw_set_transform(at, 0.12 * sin(_time * 5.0))
	_paper.draw_texture_rect(_icon, Rect2(Vector2(-dims.x * 0.5, -dims.y * 0.62), dims), false, Color.WHITE.lerp(Color(0.66, 0.48, 0.34), _brown))
	_paper.draw_set_transform(Vector2.ZERO)


func _mark(words: String, x: float, y: float, color: Color, wide: float) -> void:
	var tall := Ui.fit(Ui.BOLD, words, 26, wide)
	_paper.draw_string_outline(Ui.BOLD, Vector2(x - 200.0, y), words, HORIZONTAL_ALIGNMENT_CENTER, 400.0, tall, 9, Ui.INK)
	_paper.draw_string(Ui.BOLD, Vector2(x - 200.0, y), words, HORIZONTAL_ALIGNMENT_CENTER, 400.0, tall, color)
