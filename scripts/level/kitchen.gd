@tool
class_name Kitchen
extends Level
## The arena. Builds the room itself (floor and walls with craters) and everything that
## belongs to it: window, garden, lamp, cat flap.

const V := 0.15  ## size of one voxel of the room
const NX := 520  # 78 x 28 x 63 units
const NY := 187
const NZ := 420
const WIDTH := NX * V
const HEIGHT := NY * V
const DEPTH := NZ * V
const WINDOW := Rect2i(118, 84, 210, 76)  ## opening in the east wall: from z, from y, size z, size y
const FLAP := Rect2i(322, 0, 44, 48)  ## cat flap in the south wall: from x, from y, size x, size y
const RUG := Vector3(-8.5, 0, 6.5)  ## middle of the round rug
const RUG_SIZE := 11.0
const DOORSTEP := Vector3(-32.0, 18.05, -24.6)  ## where he steps out of the fridge: right at the top
const BED := Vector3(-32.0, 1.1, 8.0)  ## where the cat sleeps...
const SUNSPOT := Vector3(-10.5, 0, 6.0)  ## ...until there is sun somewhere else
const PORTRAIT := Vector3(-39.0, 17.0, 8.0)  ## and the proof whose kitchen this is
const START := Vector3(-24.0, 0.05, -12.0)  ## where the fight begins for him...
const CAT_START := Vector3(-12.0, 0, 8.0)  ## ...and for the cat
const CORD := Vector3(37.3, 15.3, -10.6)  ## the end of the curtain cord
const CORD_FLOOR := Vector3(31.4, 0.05, -9.6)  ## where he ends up when he has pulled it
const HOT_PLATE := Vector3(3.6, 10.8, -26.45)  ## Mom forgot to switch it off

const TILE_A := 1
const TILE_B := 2
const GROUT := 3
const PAINT := 4
const PANEL := 5
const TRIM := 6
const BRICK := 7
const MORTAR := 8
const SPLASH := 9
const SPLASH_LINE := 10
const TILE_A2 := 11
const TILE_B2 := 12
const RUG_A := 13
const RUG_B := 14
const RUG_C := 15
const PENCIL := 16
const DEEP := 248
const BACKING := 249

const COLORS := {
	TILE_A: Color8(222, 210, 190), TILE_A2: Color8(212, 198, 176), TILE_B: Color8(118, 148, 156), TILE_B2: Color8(108, 136, 146),
	GROUT: Color8(150, 142, 130), PAINT: Color8(252, 220, 164), PANEL: Color8(240, 234, 220), TRIM: Color8(250, 248, 242),
	BRICK: Color8(186, 100, 76), MORTAR: Color8(206, 190, 170), SPLASH: Color8(238, 242, 240), SPLASH_LINE: Color8(176, 206, 204),
	PENCIL: Color8(138, 124, 108), RUG_A: Color8(214, 98, 84), RUG_B: Color8(244, 226, 196), RUG_C: Color8(232, 168, 88),
	DEEP: Color8(74, 62, 56), BACKING: Color8(112, 66, 54)}

## Where the cat likes to sit and push things down from. Name, middle of the top, and how far
## from the middle it may sit.
const PERCHES := [
	["CounterDrawers", Vector3(-20.6, 10.8, -27.4), Vector3(3.4, 0, 1.6)],
	["CounterSink", Vector3(-9.7, 10.8, -27.4), Vector3(4.0, 0, 1.6)],
	["Oven", Vector3(1.2, 10.8, -27.4), Vector3(3.4, 0, 1.6)],
	["CounterEast", Vector3(28.6, 10.8, -27.4), Vector3(3.4, 0, 1.6)],
	["Table", Vector3(14.5, 9.0, 0.0), Vector3(5.6, 0, 2.8)]]
## The cat's favourite round when it has the zoomies, and the corners it runs to with the seed.
const LAPS: Array[Vector3] = [Vector3(-22, 0, -13), Vector3(-2, 0, -15.5), Vector3(21, 0, -16), Vector3(29, 0, -3), Vector3(27.5, 0, 18), Vector3(6, 0, 22), Vector3(-16, 0, 20.5), Vector3(-22, 0, 4)]
## Strength of every light in Light: with the curtains closed, and with the sun in the room.
const MOODS := {"SunBounce": Vector2(0.0, 1.5), "WindowBounce": Vector2(0.0, 1.1), "FridgeLight": Vector2(4.6, 2.0), "CabinetLight": Vector2(3.4, 1.3),
	"HoodLight": Vector2(3.4, 1.3), "CurtainGlow": Vector2(1.5, 0.0), "Moon": Vector2(0.6, 0.0), "NightLight": Vector2(2.6, 0.2)}
const FOLDS := 7  ## of the curtain, on each side
## From the foot of the table to the door on the other side, with some distance to the cat.
const TRAIL: Array[Vector3] = [Vector3(14.4, 0, -7.4), Vector3(5.0, 0, -5.2), Vector3(-5.0, 0, -4.4), Vector3(-14.5, 0, -2.0), Vector3(-19.8, 0, 5.0), Vector3(-22.4, 0, 12.6), Vector3(-28.6, 0, 19.2), Vector3(-33.0, 0, 21.8), Vector3(-38.0, 0, 23.6)]

var _trail: Node3D

## 0 with the curtains closed, 1 with the morning sun in the room.
var daylight := 1.0:
	set(value):
		daylight = clampf(value, 0.0, 1.0)
		_show_daylight()


func _ready() -> void:
	bounds = AABB(Vector3(-WIDTH * 0.5, 0, -DEPTH * 0.5), Vector3(WIDTH, HEIGHT, DEPTH))
	if Engine.is_editor_hint():
		_editor_preview()
		return
	var pal := VoxelGrid.make_palette(COLORS)
	# The five big parts are worked out side by side on all processor cores.
	var made := []
	made.resize(5)
	var work := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var g: VoxelGrid
		match i:
			0: g = _floor_grid(pal)
			1: g = _wall_north_south(pal, true)
			2: g = _wall_north_south(pal, false)
			3: g = _wall_west_east(pal, false)
			4: g = _wall_west_east(pal, true)
		made[i] = [g, VoxelMesher.picture(g, [2, 4, 5, 0, 1][i])], 5, -1, true)
	_load_models()
	WorkerThreadPool.wait_for_group_task_completion(work)
	_add_room_part(made[0], Vector3(0, -2 * V, 0), 2, {"rough": 0.3, "shine": 0.5, "rug": Vector3(RUG.x, RUG.z, RUG_SIZE)})
	_add_room_part(made[1], Vector3(0, 0, -DEPTH * 0.5 - 1.5 * V), 4)
	_add_room_part(made[2], Vector3(0, 0, DEPTH * 0.5 + 1.5 * V), 5)
	_add_room_part(made[3], Vector3(-WIDTH * 0.5 - 1.5 * V, 0, 0), 0)
	_add_room_part(made[4], Vector3(WIDTH * 0.5 + 1.5 * V, 0, 0), 1)
	_add_blocker(Vector3(0, HEIGHT + 1.0, 0), Vector3(WIDTH + 4, 2, DEPTH + 4))
	_add_ceiling_and_garden()
	build_props()
	for b: VoxelBody in find_children("*", "VoxelBody", true, false):
		b.casts_shadow = b.anchor == VoxelBody.Anchor.LOOSE or _is_in_the_sun(b)
	_lamp = body("Lamp")
	if _lamp:
		_lamp_light = OmniLight3D.new()
		_lamp_light.light_color = Color(1.0, 0.82, 0.55)
		_lamp_light.light_energy = 2.4
		_lamp_light.omni_range = 26.0
		_lamp_light.position.y = -9.2
		_lamp.add_child(_lamp_light)
	_clock = body("Clock")
	if _clock:
		for hand: Vector3 in [Vector3(0.36, 1.75, 0.38), Vector3(0.24, 2.6, 0.5)]:
			_hands.append(_add_hand(hand))
	_write_date()
	_hang_curtains()
	_tie_curtains()
	_leave_a_trail()
	dim(false)
	finish_building()
	start_walk_map()


func _process(_delta: float) -> void:
	if _hands.is_empty():
		return
	if not is_instance_valid(_clock) or _clock.count < _clock.start_count * 0.8:
		for hand in _hands:
			if is_instance_valid(hand):
				hand.queue_free()
		_hands.clear()
		return
	# It is always as late in this kitchen as it is in yours.
	var now := Time.get_time_dict_from_system()
	var hour: float = now.hour + now.minute / 60.0
	_hands[0].rotation.z = -TAU * hour / 12.0
	_hands[1].rotation.z = -TAU * now.minute / 60.0


## The calendar knows what day it is, too.
func _write_date() -> void:
	var page := body("Calendar")
	if page == null:
		return
	var today := Time.get_date_dict_from_system()
	for line: Array in [[Story.MONTHS[int(today.month) - 1], 44, -1.05], [str(today.day), 124, -2.35], [Story.DAYS[int(today.weekday)], 36, -3.65]]:
		var l := Label3D.new()
		l.text = tr(line[0])
		l.font = Ui.bold()
		l.font_size = line[1]
		l.pixel_size = 0.015
		l.outline_size = 0
		l.modulate = Color("b8392f") if line[1] > 100 else Color("4a4650")
		l.shaded = true
		l.position = Vector3(0, line[2], 0.33)
		page.add_child(l)


# --- curtains and sun ---------------------------------------------------------------

func _hang_curtains() -> void:
	var g := VoxelGrid.load_vox("res://assets/props/fine/curtain.vox")
	var mesh := VoxelMesher.whole_mesh(g, V, Vector3(-g.nx * 0.5, -g.ny, -g.nz * 0.5) * V)
	_curtain = Node3D.new()
	add_child(_curtain)
	for i in FOLDS * 2:
		var fold := MeshInstance3D.new()
		fold.mesh = mesh
		fold.material_override = load("res://shaders/curtain_material.tres")
		fold.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fold.rotation.y = -PI * 0.5
		_curtain.add_child(fold)
	for i in 2:  # these two keep the sun out
		_shades.append(_shadow_box(Vector3(WIDTH * 0.5 + 0.6, 18.5, 0), Vector3(0.3, 13.0, 1.0)))
	cord = MeshInstance3D.new()
	cord.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/fine/curtain_cord.vox"), V, Vector3(-4, -6, -4) * V)
	cord.material_override = VoxelBody.MATERIAL
	cord.position = CORD
	_curtain.add_child(cord)
	_slide_curtains(0.0)


## 0 is closed, 1 is open.
func _slide_curtains(k: float) -> void:
	var from := WINDOW.position.x * V - DEPTH * 0.5 - 1.1
	var to := from + WINDOW.size.x * V + 2.2
	for i in FOLDS * 2:
		var left := i < FOLDS
		var n := i % FOLDS
		var closed := (n + 0.5) * (to - from) * 0.5 / FOLDS
		var open := -1.6 + 1.2 + n * 0.3
		var gap := lerpf(closed, open, k)
		var fold: Node3D = _curtain.get_child(i)
		fold.position = Vector3(WIDTH * 0.5 - 0.8 + (0.16 if n % 2 else -0.1) * k, 25.2, from + gap if left else to - gap)
	var half := (to - from) * 0.5
	for i in 2:
		var wide := maxf(half * (1.0 - k) + 0.02, 0.02)
		_shades[i].scale.z = wide
		_shades[i].position.z = from + wide * 0.5 if i == 0 else to - wide * 0.5


## Closes them, and it is early in the morning again.
func close_curtains() -> void:
	for n in ["CurtainLeft", "CurtainRight"]:
		var side := body(n)
		if side:
			side.queue_free()
	_curtain.visible = true
	_slide_curtains(0.0)
	daylight = 0.0
	_look_again()


func open_curtains(seconds: float) -> void:
	if daylight > 0.0:
		return
	($Light/Sun as Light3D).visible = true
	_opening = create_tween()
	_opening.tween_method(func(k: float) -> void:
		_slide_curtains(k)
		daylight = maxf(k, 0.02), 0.0, 1.0, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await _opening.finished
	_look_again()


## Open, right now, and tied to the side.
func let_the_sun_in() -> void:
	if _opening:
		_opening.kill()
	_tie_curtains()
	daylight = 1.0
	_look_again()


## Pulled aside they are ordinary things again, so they can be torn down.
func _tie_curtains() -> void:
	_curtain.visible = false
	_slide_curtains(1.0)
	var from := WINDOW.position.x * V - DEPTH * 0.5
	for side: Array in [["CurtainLeft", from - 1.0], ["CurtainRight", from + WINDOW.size.x * V + 1.0]]:
		if body(side[0]) == null:
			var b := make("fine/curtain_side", Vector3(WIDTH * 0.5 - 0.02, 18.9, side[1]), V, VoxelBody.Anchor.BACK, "paper", -PI * 0.5)
			b.name = side[0]


func _show_daylight() -> void:
	var world := get_node_or_null("Light/World") as WorldEnvironment
	if world == null:
		return
	var env := world.environment
	env.ambient_light_sky_contribution = daylight
	env.volumetric_fog_density = lerpf(0.0028, 0.0034, daylight)
	env.volumetric_fog_albedo = Color(0.72, 0.84, 1.0).lerp(Color(1.0, 0.92, 0.8), daylight)
	for n: String in MOODS:
		(get_node("Light/" + n) as Light3D).light_energy = lerpf(MOODS[n].x, MOODS[n].y, daylight)
	($Light/Sun as Light3D).visible = daylight > 0.0


## While he is under the sideboard nobody needs the sun.
func dim(on: bool) -> void:
	var env := ($Light/World as WorldEnvironment).environment
	if on:
		daylight = 0.0
		env.ambient_light_energy = 0.34
	else:
		env.ambient_light_energy = 0.56
		daylight = 1.0


## The floor mirrors a picture of the room. This takes a new one.
func _look_again() -> void:
	var mirror: ReflectionProbe = $Light/Mirror
	mirror.update_mode = ReflectionProbe.UPDATE_ALWAYS
	await get_tree().process_frame
	await get_tree().process_frame
	if is_inside_tree():
		mirror.update_mode = ReflectionProbe.UPDATE_ONCE


## On the rug nobody hears his steps.
func is_soft(at: Vector3) -> bool:
	return at.y < 0.6 and Vector2(at.x - RUG.x, at.z - RUG.z).length() < RUG_SIZE


## A hand of the clock: how wide, how long, how far in front of the wall.
func _add_hand(look: Vector3) -> Node3D:
	var middle := Node3D.new()
	middle.position = Vector3(0, 0, look.z)
	_clock.add_child(middle)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(look.x, look.y, 0.12)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("302e36")
	mat.roughness = 1.0
	mesh.material = mat
	mi.mesh = mesh
	mi.position.y = look.y * 0.5 - 0.25
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	middle.add_child(mi)
	return middle


## Reads all the furniture files at the same time, that saves a second of loading.
func _load_models() -> void:
	var names := {}
	for prop: VoxelProp in find_children("*", "VoxelProp", true, false):
		names[prop.model] = true
	VoxelGrid.load_many(names.keys())


func _on_damaged(b: VoxelBody, lost: int) -> void:
	super(b, lost)
	if b == _lamp and _lamp_light and b.count < b.start_count - 6:
		_lamp_light.queue_free()
		_lamp_light = null


## The sun only comes in through the window. Follows its rays back from the corners of a thing.
func _is_in_the_sun(b: VoxelBody) -> bool:
	var ray := ($Light/Sun as Node3D).global_basis.z
	var size := Vector3(b.grid.nx, b.grid.ny, b.grid.nz) * b.voxel
	var seen := Rect2()
	for i in 8:
		var at := b.global_transform * (b.origin + size * Vector3(i & 1, i >> 1 & 1, i >> 2))
		at += ray * maxf((WIDTH * 0.5 - at.x) / ray.x, 0.0)
		seen = Rect2(at.z, at.y, 0, 0) if i == 0 else seen.expand(Vector2(at.z, at.y))
	return seen.intersects(Rect2(WINDOW.position.x * V - DEPTH * 0.5, WINDOW.position.y * V, WINDOW.size.x * V, WINDOW.size.y * V))


func safe_place(near: Vector3) -> Vector3:
	return nearest_walkable(near) + Vector3.UP


func _add_ceiling_and_garden() -> void:
	_flat_box(Vector3(0, HEIGHT + 0.1, 0), Vector3(WIDTH, 0.2, DEPTH), Color8(250, 244, 230), false)
	# The walls are thin shells, so invisible blocks do the shadow work around the window.
	var x := WIDTH * 0.5 + 0.3
	var z0 := WINDOW.position.x * V - DEPTH * 0.5
	var z1 := z0 + WINDOW.size.x * V
	var y0 := WINDOW.position.y * V
	var y1 := y0 + WINDOW.size.y * V
	_shadow_box(Vector3(0, HEIGHT + 1.0, 0), Vector3(WIDTH + 6, 1, DEPTH + 60))
	_shadow_box(Vector3(x, y0 * 0.5, 0), Vector3(0.4, y0, DEPTH + 60))
	_shadow_box(Vector3(x, (y1 + HEIGHT + 1) * 0.5, 0), Vector3(0.4, HEIGHT + 1 - y1, DEPTH + 60))
	_shadow_box(Vector3(x, HEIGHT * 0.5, z0 - 30), Vector3(0.4, HEIGHT + 2, 60))
	_shadow_box(Vector3(x, HEIGHT * 0.5, z1 + 30), Vector3(0.4, HEIGHT + 2, 60))
	_shadow_box(Vector3(x, (y0 + y1) * 0.5, 0), Vector3(0.3, 0.36, DEPTH))
	for i in range(1, 4):
		_shadow_box(Vector3(x, (y0 + y1) * 0.5, z0 + (z1 - z0) * i / 4.0), Vector3(0.3, y1 - y0, 0.48))
	_plant_garden()
	var fx := (FLAP.position.x + FLAP.size.x * 0.5) * V - WIDTH * 0.5
	garden_glow = _flat_box(Vector3(fx, 3.6, DEPTH * 0.5 + 2.8), Vector3(11.0, 9.0, 0.1), Color(1.0, 0.95, 0.78), true)
	flap_place = Vector3(fx, 0, DEPTH * 0.5)
	flap = Node3D.new()
	flap.position = Vector3(fx, FLAP.size.y * V, DEPTH * 0.5 + 0.1)
	add_child(flap)
	var g := VoxelGrid.load_vox("res://assets/props/fine/flap.vox")
	var door := MeshInstance3D.new()
	door.mesh = VoxelMesher.whole_mesh(g, V)
	door.material_override = VoxelBody.MATERIAL
	door.position.y = -g.ny * V * 0.5
	door.rotation.y = PI
	flap.add_child(door)
	var frame := MeshInstance3D.new()
	frame.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/fine/flap_frame.vox"), V, Vector3(-28, 0, -3) * V)
	frame.material_override = VoxelBody.MATERIAL
	frame.position = Vector3(fx, 0, DEPTH * 0.5 - 0.1)
	add_child(frame)
	_flap_lamp = OmniLight3D.new()
	_flap_lamp.omni_range = 5.0
	_flap_lamp.position = Vector3(fx, FLAP.size.y * V + 0.5, DEPTH * 0.5 - 1.1)
	add_child(_flap_lamp)
	var bulb := _flat_box(Vector3(0, 0, 0.35), Vector3(0.36, 0.24, 0.2), Color.WHITE, true)
	bulb.reparent(_flap_lamp, false)
	lock_flap(true)


## A tiny light on the frame shows whether it is locked.
func lock_flap(on: bool) -> void:
	var color := Color(1.0, 0.16, 0.10) if on else Color(0.35, 1.0, 0.45)
	_flap_lamp.light_color = color
	_flap_lamp.light_energy = 1.6 if on else 2.4
	var bulb: MeshInstance3D = _flap_lamp.get_child(0)
	((bulb.mesh as BoxMesh).material as StandardMaterial3D).albedo_color = color * 2.2


var garden_glow: MeshInstance3D
var _flap_lamp: OmniLight3D  ## red: locked
var cord: MeshInstance3D  ## of the curtain
var _curtain: Node3D
var _opening: Tween
var _shades: Array[MeshInstance3D] = []
var flap: Node3D
var flap_place := Vector3.ZERO  ## the way out
var _clock: VoxelBody
var _hands: Array[Node3D] = []
var _lamp: VoxelBody
var _lamp_light: OmniLight3D


## Swings open with a gust of wind that clears whatever landed in front of it.
func open_flap() -> void:
	for b: VoxelBody in VoxelBody.loose_ones().duplicate():
		var away := b.global_position - flap_place
		if not b.freeze and Vector2(away.x, away.z).length() < 8.0:
			b.sleeping = false
			b.linear_velocity = Vector3(signf(away.x + 0.01) * 7.0, 5.0, -6.0)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.93, 0.7)
	light.light_energy = 0.0
	light.omni_range = 20.0
	light.position = flap_place + Vector3(0, 3.6, -1.2)
	add_child(light)
	var t := create_tween().set_parallel()
	t.tween_property(flap, "rotation:x", -1.9, 1.1).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_property(light, "light_energy", 3.5, 1.4)


## What can be seen through the window: grass, a fence, apple trees, and the sun.
func _plant_garden() -> void:
	_flat_box(Vector3(78, 1.0, 0), Vector3(66, 2, 220), Color8(150, 188, 92), false)
	_flat_box(Vector3(128, 9.0, 40), Vector3(20, 16, 90), Color8(128, 170, 96), false)
	_flat_box(Vector3(132, 13.0, -50), Vector3(20, 22, 80), Color8(116, 160, 100), false)
	for thing: Array in [["tree_out", Vector3(70, 14.0, -26), 0.27], ["tree_out", Vector3(86, 17.0, 27), 0.34], ["fence", Vector3(62, 4.6, -22), 0.27], ["fence", Vector3(62, 4.6, 10), 0.27], ["fence", Vector3(62, 4.6, 42), 0.27]]:
		var mi := MeshInstance3D.new()
		mi.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/fine/%s.vox" % thing[0]), thing[2])
		mi.material_override = VoxelBody.MATERIAL
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = thing[1]
		mi.rotation.y = -PI * 0.5 if thing[0] == "fence" else (thing[1] as Vector3).z
		add_child(mi)
	var sky := _flat_box(Vector3(150, 40, 0), Vector3(0.4, 200, 420), Color.WHITE, true)
	var blend := Gradient.new()
	blend.colors = PackedColorArray([Color(0.38, 0.62, 0.86), Color(0.58, 0.76, 0.90), Color(0.92, 0.80, 0.62)])
	blend.offsets = PackedFloat32Array([0.0, 0.42, 0.72])
	var picture := GradientTexture2D.new()
	picture.gradient = blend
	picture.fill_to = Vector2(0, 1)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = picture
	mat.uv1_triplanar = false
	sky.mesh = QuadMesh.new()
	(sky.mesh as QuadMesh).size = Vector2(420, 200)
	sky.material_override = mat
	sky.rotation.y = -PI * 0.5


func _floor_grid(pal: PackedColorArray) -> VoxelGrid:
	const TILE := 27
	var g := VoxelGrid.create(Vector3i(NX, 2, NZ), pal)
	g.fill_box(Vector3i.ZERO, Vector3i(NX, 1, NZ), DEEP)
	for z in NZ:
		var i := g.index(0, 1, z)
		var tz := (z + 9) % TILE
		var row := (z + 9) / TILE
		var rz := (z + 0.5) * V - DEPTH * 0.5 - RUG.z
		for x in NX:
			var tx := (x + 4) % TILE
			var c := GROUT
			var rx := (x + 0.5) * V - WIDTH * 0.5 - RUG.x
			var r := rx * rx + rz * rz
			if r < RUG_SIZE * RUG_SIZE:
				var ring := int(sqrt(r) / 1.35)
				c = [RUG_C, RUG_B, RUG_A][ring % 3]
			elif tx > 1 and tz > 1:
				var column := (x + 4) / TILE
				var worn := (column * 7 + row * 13) % 5 < 2
				if (column + row) % 2 == 0:
					c = TILE_A2 if worn else TILE_A
				else:
					c = TILE_B2 if worn else TILE_B
			g.cells[i] = c
			i += 1
	return g


func _wall_color(along: int, y: int, splash: bool) -> int:
	if y < 8 or (y > 71 and y < 76):
		return TRIM
	if splash and y > 75 and y < 112:
		return SPLASH_LINE if y % 10 == 0 or (along + (y / 10 % 2) * 10) % 20 == 0 else SPLASH
	if y < 72:
		return TRIM if along % 20 < 2 else PANEL
	if y > NY - 9:
		return TRIM
	return PAINT


func _brick(along: int, y: int) -> int:
	return MORTAR if y % 8 == 0 or (along + (y / 8 % 2) * 10) % 20 == 0 else BRICK


## Somebody climbed out of the bowl on the table last night. He went around the cat, and under the door.
func _leave_a_trail() -> void:
	_trail = Node3D.new()
	add_child(_trail)
	var pal := VoxelGrid.make_palette({1: Color8(150, 170, 72), 2: Color8(124, 140, 50), 3: Color8(174, 188, 98)})
	var way := Curve3D.new()
	for i in TRAIL.size():
		var smooth := (TRAIL[mini(i + 1, TRAIL.size() - 1)] - TRAIL[maxi(i - 1, 0)]) * 0.17
		way.add_point(TRAIL[i], -smooth, smooth)
	var steps := int(way.get_baked_length() / 0.85)
	for kind in 3:  # the further he went, the less was left on his feet
		var g := VoxelGrid.create(Vector3i(5, 1, 8), pal)
		for z in 8:
			for x in 5:
				if Vector2((x - 2.0) / 2.6, (z - 3.5) / 4.0).length() < 1.0 and randf() < [1.0, 0.74, 0.46][kind]:
					g.cells[g.index(x, 0, z)] = [1, 1, 1, 2, 3].pick_random()
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = VoxelMesher.whole_mesh(g, 0.062)
		var places: Array[Transform3D] = []
		for i in steps:
			if mini(i * 3 / steps, 2) != kind:
				continue
			var at := way.sample_baked(i * 0.85)
			var ahead := (way.sample_baked(i * 0.85 + 0.4) - at).normalized()
			var side := ahead.cross(Vector3.UP) * (0.24 if i % 2 else -0.24)
			places.append(Transform3D(Basis.looking_at(ahead.rotated(Vector3.UP, randf_range(-0.2, 0.2)), Vector3.UP), at + side + Vector3.UP * 0.012))
		many.instance_count = places.size()
		for i in places.size():
			many.set_instance_transform(i, places[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = many
		mi.material_override = VoxelBody.MATERIAL
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_trail.add_child(mi)
	var smear := VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/room/smear_guac.vox"), 0.07)
	for spot: Array in [[Vector3(15.7, 9.0, -4.7), 0.4], [TRAIL[0], 2.0], [TRAIL[-1], 1.4]]:
		var mi := MeshInstance3D.new()
		mi.mesh = smear
		mi.material_override = VoxelBody.MATERIAL
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = Transform3D(Basis(Vector3.UP, spot[1]) * Basis(Vector3.RIGHT, -PI * 0.5), spot[0] + Vector3.UP * 0.01)
		_trail.add_child(mi)


## The opening film plays two days earlier. Nobody has made guacamole yet, and nobody has walked away
## from it.
func before_thursday() -> void:
	_trail.queue_free()
	for n in ["GuacBowl", "MomList"]:
		var b := body(n)
		if b:
			b.queue_free()


## Pencil lines next to the door. Somebody was measured here every birthday.
func _is_pencil(x: int, y: int) -> bool:
	for mark: Vector3i in [Vector3i(44, 8, 1), Vector3i(54, 9, 2), Vector3i(62, 7, 3), Vector3i(69, 9, 4), Vector3i(77, 8, 5)]:
		if y == mark.x and x >= 397 and x < 397 + mark.y:
			return true
		if y == mark.x + 2 and x >= 398 and x < 398 + mark.z * 2 and x % 2 == 0:  # how old
			return true
	return false


func _wall_north_south(pal: PackedColorArray, north: bool) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(NX, NY, 3), pal)
	var inner := 2 if north else 0
	for y in NY:
		var front := g.index(0, y, inner)
		var middle := g.index(0, y, 1)
		var back := g.index(0, y, 2 - inner)
		for x in NX:
			if not north and FLAP.has_point(Vector2i(x, y)):
				continue
			g.cells[front + x] = PENCIL if not north and _is_pencil(x, y) else _wall_color(x, y, north)
			g.cells[middle + x] = _brick(x, y)
			g.cells[back + x] = BACKING
	return g


func _wall_west_east(pal: PackedColorArray, east: bool) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(3, NY, NZ), pal)
	var frame := WINDOW.grow(6)
	for z in NZ:
		for y in NY:
			var c := _wall_color(z, y, false)
			var i := g.index(0, y, z)
			if east and frame.has_point(Vector2i(z, y)):
				if WINDOW.has_point(Vector2i(z, y)):
					var wz := z - WINDOW.position.x
					var wy := y - WINDOW.position.y
					if wz % 52 < 3 or wy < 3 or wy > WINDOW.size.y - 4 or absi(wy - WINDOW.size.y / 2) < 2:
						g.cells[i + 1] = TRIM
					continue
				c = TRIM
			g.cells[i] = c if east else BACKING
			g.cells[i + 1] = _brick(z, y)
			g.cells[i + 2] = BACKING if east else c
	return g


func _editor_preview() -> void:
	for part in [
		[Vector3(0, -0.15, 0), Vector3(WIDTH, 0.3, DEPTH), COLORS[TILE_A]],
		[Vector3(0, HEIGHT * 0.5, -DEPTH * 0.5 - 0.2), Vector3(WIDTH, HEIGHT, 0.4), COLORS[PAINT]],
		[Vector3(-WIDTH * 0.5 - 0.2, HEIGHT * 0.5, 0), Vector3(0.4, HEIGHT, DEPTH), COLORS[PAINT]]]:
		var mi := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = part[1]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = part[2]
		mesh.material = mat
		mi.mesh = mesh
		mi.position = part[0]
		add_child(mi, false, Node.INTERNAL_MODE_BACK)
