class_name FridgeOpening
extends Node3D
## How it all began: Mom, the groceries, the knife. We only ever see her hands.
## A little film set far away from the fridge, plus the shots inside it.

const SET := Vector3(300, 0, 0)  ## where the cutting board stands

var game: FridgeChapter
var _hand: Node3D  ## holds things
var _fist: Node3D  ## holds the knife
var _whole: MeshInstance3D
var _mine: HeroModel
var _other: HeroModel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_hand = _prop("hand_hold", 0.085, Vector3(-11, -14, -58))
	_fist = _prop("hand_fist", 0.085, Vector3(-11, -13, -54))
	var knife := _mesh("knife", 0.06, Vector3(-2, -9, -14))
	knife.position = Vector3(0, -0.05, 0.1)
	_fist.add_child(knife)
	_whole = _mesh("avocado_whole", 1.7 / 5.128 * 0.0583792, Vector3(-19.5, -28.5, -19))
	add_child(_whole)
	_build_set()
	for thing: Node3D in [_hand, _fist, _whole]:
		thing.visible = false


func _mesh(model: String, voxel: float, corner: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/%s.vox" % model), voxel, corner * voxel)
	mi.material_override = VoxelBody.MATERIAL
	return mi


func _prop(model: String, voxel: float, corner: Vector3) -> Node3D:
	var holder := Node3D.new()
	holder.add_child(_mesh(model, voxel, corner))
	add_child(holder)
	return holder


func _box(at: Vector3, size: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mesh.material = mat
	mi.mesh = mesh
	mi.position = SET + at
	add_child(mi)


func _build_set() -> void:
	_box(Vector3(0, -1.0, 0), Vector3(40, 2, 9), Color("5b6472"))
	_box(Vector3(0, 6, -6.5), Vector3(40, 16, 0.5), Color("f0e2c4"))
	for i in 14:
		for j in 4:
			_box(Vector3(-10.4 + i * 1.6 + (0.8 if j % 2 else 0.0), 0.75 + j * 1.0, -6.2), Vector3(1.5, 0.9, 0.2), Color("dfece8") if (i * 3 + j) % 5 else Color("bcd8d4"))
	var board := _mesh("cutting_board", 0.07, Vector3(-40, 0, -27))
	board.position = SET
	add_child(board)
	for item: Array in [["jar_pasta", Vector3(-4.6, 0, -3.6), 0.2], ["mug", Vector3(4.4, 0, -3.4), 0.17], ["plates", Vector3(6.4, 0, -3.8), 0.2], ["milk", Vector3(-6.6, 0, -3.4), 0.2]]:
		var g := VoxelGrid.load_vox("res://assets/props/%s.vox" % item[0])
		var mi := _mesh(item[0], item[2], Vector3(-g.nx * 0.5, 0, -g.nz * 0.5))
		mi.position = SET + item[1]
		add_child(mi)


## Moves something and waits for it, unless the player skips.
func _go(what: Node3D, to: Vector3, seconds: float, ease_type := Tween.EASE_IN_OUT) -> void:
	var t := create_tween()
	t.tween_property(what, "global_position", to, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(ease_type)
	await game._wait(seconds)


func _lens(blur_from: float) -> void:
	var a := CameraAttributesPractical.new()
	a.dof_blur_far_enabled = true
	a.dof_blur_far_distance = blur_from
	a.dof_blur_far_transition = blur_from * 0.8
	a.dof_blur_amount = 0.09
	game.eye.camera.attributes = a


## The whole film. Returns early when skipped, the chapter tidies up either way.
func play() -> void:
	var fridge := game.fridge
	var hud := game.hud
	game.hero.visible = false
	Sfx.music(false)
	Sfx.play("door", 0.7, 0.8)
	await game._wait(0.9)
	Sfx.play("hum", 0.75)
	game._say(Story.OPENING_1)
	await game._wait(1.6)
	Sfx.play("crinkle", 0.8)
	await game._wait(1.5)
	await game._read()

	# 1. From inside: the door opens, a hand puts him on the top shelf.
	if game._skip: return
	game.show_melon(false)
	var spot := Vector3(-12.4, FridgeChapter.TOP, 2.2)
	fridge.open_door(0.0)
	_whole.visible = true
	_whole.rotation = Vector3(0, 0.5, 0)
	_hand.visible = true
	_hand.rotation = Vector3(0.35, PI, 0)
	_carry(spot + Vector3(0.6, 5.0, 9.0))
	game._camera(Vector3(-14.8, FridgeChapter.TOP + 1.1, -3.6), Vector3(-10.8, FridgeChapter.TOP + 2.3, 7.0), 58.0)
	hud.say("")
	hud.fade(false, 0.5)
	await game._wait(0.5)
	Sfx.play("door", 0.9)
	_door(1.0, 1.0)
	await game._wait(0.7)
	await _carry_to(spot, 1.7)
	Sfx.play_at("stick", spot, 0.6, 0.7)
	await game._wait(0.25)
	await _go(_hand, spot + Vector3(1.6, 5.5, 10.0), 0.9, Tween.EASE_IN)
	if game._skip: return
	_door(0.0, 0.8)
	await game._wait(0.55)
	Sfx.play("door", 1.0, 0.85)
	await game._wait(0.9)
	game._say(Story.OPENING_2)
	await game._read()
	hud.say("")
	await hud.fade(true, 0.4, Color(0.02, 0.02, 0.03))

	# 2. The cutting board.
	game.show_melon(true)
	if game._skip: return
	_hand.visible = false
	fridge.daylight(1.0)
	_lens(9.0)
	_whole.position = SET + Vector3(0, 0.35 + 0.38, 0.2)
	_whole.rotation = Vector3(0, 0, PI * 0.5)
	_fist.visible = true
	_fist.rotation = Vector3(0, -PI * 0.5, 0)
	_fist.global_position = SET + Vector3(4.4, 4.4, 0.2)
	game._camera(SET + Vector3(-2.6, 2.6, 4.4), SET + Vector3(0.3, 0.7, 0), 44.0)
	game._glide(SET + Vector3(-1.4, 2.4, 3.9), SET + Vector3(0.2, 0.6, 0), 3.4, 40.0)
	hud.fade(false, 0.35)
	game._say(Story.OPENING_3)
	await game._wait(1.3)
	await _go(_fist, SET + Vector3(2.1, 2.5, 0.2), 0.9)
	await game._wait(0.45)
	if game._skip: return
	await _go(_fist, SET + Vector3(2.0, 0.95, 0.2), 0.10, Tween.EASE_IN)
	Sfx.play("knife", 1.2)
	hud.say("")
	hud.blink(Color(1, 1, 1), 0.35)
	game.eye.shake(0.45)
	_split()
	await _go(_fist, SET + Vector3(4.8, 4.6, 0.8), 0.8)
	await game._wait(0.7)

	# 3. One half leaves.
	if game._skip: return
	game._glide(SET + Vector3(-0.5, 3.0, 3.4), SET + Vector3(0.0, 0.5, 0.1), 2.6, 40.0)
	_fist.visible = false
	_hand.visible = true
	_hand.rotation = Vector3(0.9, PI * 1.12, 0)
	_hand.global_position = SET + Vector3(2.4, 5.0, 4.0)
	await _go(_hand, _other.global_position + Vector3(0.05, 0.62, 0.55), 1.0)
	await game._wait(0.2)
	var grip := _other.global_position - _hand.global_position
	var away := create_tween()
	away.tween_method(func(k: float) -> void:
		_hand.global_position = (SET + Vector3(1.0, 0.9, 0.9)).lerp(SET + Vector3(4.5, 6.5, 5.0), k * k)
		_other.global_position = _hand.global_position + grip, 0.0, 1.0, 1.1)
	game._say(Story.OPENING_4)
	await game._read()
	hud.say("")
	await hud.fade(true, 0.5, Color(0.02, 0.02, 0.03))

	# 4. Back into the fridge, bottom drawer.
	if game._skip: return
	game.eye.camera.attributes = null
	_mine.visible = false
	var home: Vector3 = FridgeChapter.SPOTS[0].at
	var hero := game.hero
	hero.visible = true
	hero.model.undress()
	hero.place(home + Vector3(0.4, 4.5, 9.0), FridgeChapter.SPOTS[0].yaw)
	hero.set_physics_process(false)
	_hand.rotation = Vector3(0.35, PI, 0)
	fridge.open_door(1.0)
	game._camera(home + Vector3(3.6, 2.1, -3.4), home + Vector3(-0.1, 1.3, 0.5), 50.0)
	var lift := func(k: float) -> void:
		hero.global_position = (home + Vector3(0.4, 4.5, 9.0)).lerp(home, k)
		_hand.global_position = hero.global_position + Vector3(0.0, 1.45, 0.35)
	lift.call(0.0)
	hud.fade(false, 0.4)
	create_tween().tween_method(lift, 0.0, 1.0, 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await game._wait(1.75)
	Sfx.play_at("stick", home, 0.6, 0.7)
	await _go(_hand, home + Vector3(1.4, 5.5, 10.0), 0.8, Tween.EASE_IN)
	if game._skip: return
	_door(0.0, 0.8)
	await game._wait(0.55)
	Sfx.play("door", 1.0, 0.85)
	await game._wait(1.0)


func _carry(at: Vector3) -> void:
	_whole.global_position = at + Vector3.UP * 0.56
	_hand.global_position = at + Vector3(0.0, 1.5, 0.3)


func _carry_to(to: Vector3, seconds: float) -> void:
	var from := _whole.global_position - Vector3.UP * 0.56
	create_tween().tween_method(func(k: float) -> void: _carry(from.lerp(to, k)), 0.0, 1.0, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await game._wait(seconds)


func _door(to: float, seconds: float) -> void:
	var from := 1.0 - to
	create_tween().tween_method(game.fridge.open_door, from, to, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if to > 0.5 else Tween.EASE_IN)


## The knife went through: two halves on their backs.
func _split() -> void:
	_whole.visible = false
	for i in 2:
		var half := HeroModel.new()
		add_child(half)
		half.undress()
		half.has_seed = i == 0
		var holder := SET + Vector3(-0.75 if i == 0 else 0.85, 0.36, 0.25)
		# On its back, tip away from us. Its middle is a good bit above its feet.
		half.global_basis = Basis(Vector3.UP, PI + (0.25 if i == 0 else -0.3)) * Basis(Vector3.RIGHT, PI * 0.5)
		half.global_position = holder - half.global_basis.y * 0.62 + Vector3.UP * 0.30
		half.squash(0.3)
		if i == 0:
			_mine = half
		else:
			_other = half
	Debris.puff(SET + Vector3(0, 0.8, 0.2), Color("b9d15a"), 16, 0.05, 2.4)


## Eyes, arms, legs. One pop at a time.
func wake_up() -> void:
	var hero := game.hero
	var m := hero.model
	var at := hero.global_position
	game._camera(at + Vector3(4.0, 1.1, -0.6), at + Vector3(0, 0.72, 0), 34.0)
	hero.model.rotation.y = -PI * 0.5
	create_tween().tween_method(game.fridge.darkness, 0.0, 1.0, 0.7)
	await game._wait(1.7)
	if game._skip: return
	for eye in 2:
		m.show_face(eye + 1, false)
		m.squash(-0.16)
		Sfx.play("pop", 0.9, 1.0 + eye * 0.18)
		await game._wait(0.55)
	create_tween().tween_method(game.fridge.darkness, 1.0, 0.0, 1.6)
	await game._wait(0.9)
	if game._skip: return
	for arm in 2:
		_grow(func(k: float) -> void: m.pose.arms[arm] = k)
		m.squash(0.14)
		Sfx.play("pop", 0.9, 0.86 + arm * 0.12)
		await game._wait(0.5)
	await game._wait(0.35)
	if game._skip: return
	game._glide(at + Vector3(4.6, 1.5, -0.8), at + Vector3(0, 0.95, 0), 0.7, 38.0)
	_grow(func(k: float) -> void: m.pose.legs = k)
	m.squash(-0.3)
	Sfx.play("pop", 1.0, 0.7)
	await game._wait(0.9)
	m.show_face(2, true)
	Sfx.play("pop", 0.8, 1.3)
	m.squash(0.2)
	await game._wait(0.8)


func _grow(set_it: Callable) -> void:
	var t := create_tween()
	t.tween_method(set_it, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(set_it.bind(1.0))
