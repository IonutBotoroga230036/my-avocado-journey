class_name DoorRack
extends Node3D
## The basket in the door of the fridge. He crosses it from lid to lid, and every one of them
## wobbles more the longer he stands on it. In the middle it holds longest.

const BOTTOM := 73.0
const MIDDLE := 5.7  ## of the basket, in z
const TIPS_OVER := 0.3  ## how far a bottle can lean
## Model, where it stands, and what is in it.
const BOTTLES := [
	["mustard_jar", 5.2, Color("e8b83c")], ["soda_can", 1.9, Color("f6e6a8")], ["ketchup_top", -1.3, Color("c62224")], ["pickles", -4.4, Color("84a83e")]]
const CORK := Vector3(10.3, 80.0, MIDDLE)  ## on top of the big green one. Hard to get to.

var hero: Avocado
var _level: Level
var _bottles: Array[Dictionary] = []


func build(level: Level) -> void:
	_level = level
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color8(206, 214, 224)
	chrome.metallic = 0.85
	chrome.roughness = 0.25
	var white := StandardMaterial3D.new()
	white.albedo_color = Color8(214, 224, 232)
	white.roughness = 0.35
	var x0 := -6.2
	var x1 := 12.0
	for z: float in [4.3, 5.2, 6.1, 6.9]:
		_rod(Vector3(x0, BOTTOM - 0.1, z), Vector3(x1, BOTTOM - 0.1, z), 0.14, chrome)
	for y: float in [73.7, 74.4]:
		_rod(Vector3(x0, y, 4.3), Vector3(x1, y, 4.3), 0.16, chrome)
	for i in 14:
		var x := lerpf(x0, x1, i / 13.0)
		_rod(Vector3(x, BOTTOM - 0.1, 4.3), Vector3(x, BOTTOM - 0.1, 6.95), 0.12, chrome)
		_rod(Vector3(x, BOTTOM - 0.1, 4.3), Vector3(x, 74.4, 4.3), 0.12, chrome)
	_rod(Vector3(x0, 74.4, 6.8), Vector3(x1, 74.4, 6.8), 0.4, white)
	for b: Array in BOTTLES:
		var one := {"model": b[0], "at": Vector3(b[1], BOTTOM, MIDDLE), "color": b[2], "lean": Vector2.ZERO, "speed": Vector2.ZERO, "on": 0.0, "falling": false}
		_bottles.append(one)
		_stand_up(one)
	var big := level.make("fridge/champagne", Vector3(CORK.x, BOTTOM, MIDDLE), 0.1, VoxelBody.Anchor.FLOOR, "glass", 0.0, self)
	big.name = "Champagne"
	big.toughness = 1.6


func _rod(from: Vector3, to: Vector3, thick: float, material: Material) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = (to - from).abs().max(Vector3.ONE * thick)
	box.material = material
	mi.mesh = box
	mi.position = (from + to) * 0.5
	add_child(mi)


func _stand_up(b: Dictionary) -> void:
	var body := _level.make("fridge/" + str(b.model), b.at, 0.1, VoxelBody.Anchor.FLOOR, "glass", 0.0, self)
	body.surface = "bottle"
	body.toughness = 1.4
	body.stepped_on.connect(func() -> void: b.on = 0.12)
	b.body = body
	b.lean = Vector2.ZERO
	b.speed = Vector2.ZERO
	b.on = 0.0
	b.falling = false


## Puts everything back that fell down.
func tidy_up() -> void:
	for b in _bottles:
		var body: Variant = b.body
		if is_instance_valid(body) and not (body as Node).is_queued_for_deletion():
			if not b.falling and (body as VoxelBody).count > (body as VoxelBody).start_count * 0.9:
				b.lean = Vector2.ZERO
				b.speed = Vector2.ZERO
				(body as VoxelBody).transform = Transform3D(Basis.IDENTITY, b.at)
				continue
			(body as VoxelBody).queue_free()
		_stand_up(b)


func _physics_process(delta: float) -> void:
	if hero == null:
		return
	for b in _bottles:
		var body: Variant = b.body
		if not is_instance_valid(body) or (body as Node).is_queued_for_deletion():
			continue
		if b.falling:
			_watch_fall(b, body)
			continue
		b.on = maxf(float(b.on) - delta, 0.0)
		var lean: Vector2 = b.lean
		var speed: Vector2 = b.speed
		if b.on > 0.0 and hero.global_position.y > (b.at as Vector3).y + 1.0:
			var off := Vector2(hero.global_position.x - (b.at as Vector3).x, hero.global_position.z - (b.at as Vector3).z)
			if off.length() > 0.12:
				speed += off * 1.9 * delta
			speed += lean * 4.4 * delta
			speed += Vector2(sin(Time.get_ticks_msec() * 0.013), cos(Time.get_ticks_msec() * 0.011)) * 0.25 * delta
			speed *= exp(-0.4 * delta)
		else:
			speed -= lean * 42.0 * delta
			speed *= exp(-3.2 * delta)
		lean += speed * delta
		b.speed = speed
		if lean.length() > TIPS_OVER:
			_tip_over(b, body)
			continue
		if lean.length() > 0.02 and (b.lean as Vector2).length() <= 0.02 and b.on > 0.0:
			Sfx.play_at("clink", body.global_position + Vector3.UP * 2.0, 0.7)
		if lean == b.lean:
			continue
		b.lean = lean
		_show_lean(b, body)


## Turns it around the edge of its foot.
func _show_lean(b: Dictionary, body: VoxelBody) -> void:
	var lean: Vector2 = b.lean
	var angle := lean.length()
	if angle < 0.0005:
		body.transform = Transform3D(Basis.IDENTITY, b.at)
		return
	var axis := Vector3(lean.y, 0, -lean.x).normalized()
	var edge := Vector3(lean.x, 0, lean.y).normalized() * 0.7
	var turn := Basis(axis, angle)
	body.transform = Transform3D(turn, (b.at as Vector3) + edge - turn * edge)


func _tip_over(b: Dictionary, body: VoxelBody) -> void:
	b.falling = true
	var lean: Vector2 = b.lean
	Stats.add("bottles")
	Sfx.play_at("clink", body.global_position + Vector3.UP * 2.0, 1.0, 0.8)
	body.anchor = VoxelBody.Anchor.LOOSE
	body.surface = ""
	body.freeze = false
	body.angular_velocity = Vector3(lean.y, 0, -lean.x).normalized() * 1.8
	body.linear_velocity = Vector3(lean.x, 0, lean.y).normalized() * 1.6 + Vector3.DOWN * 2.0 + Vector3(0, 0, -1.2)
	body.collision_mask = 0b1


func _watch_fall(b: Dictionary, body: VoxelBody) -> void:
	if body.global_position.y > Fridge.ROOF + 1.0:
		return
	Sfx.play_at("glass", body.global_position, 1.0, 0.9)
	Sfx.play_at("splat", body.global_position, 0.7, 0.9)
	Debris.puff(body.global_position + Vector3.UP * 0.6, b.color, 34, 0.12, 5.0, Vector3.UP * 3.0)
	body.crumble()
