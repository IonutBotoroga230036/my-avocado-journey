class_name Digger
extends Toy
## A teaspoon, and nothing else. He digs wherever the keys point: along, down, or up like a flight of
## stairs. Seen from the side, so there is only left, right, up and down.
##
## It is not really a toy. It is what is left when all the toys are gone: he walks slower, he can't jump
## very high any more, and he does not throw anything.

signal scooped(at: Vector2, much: int)
signal struck(at: Vector2)  ## stone
signal burnt
signal refused(up: bool)  ## not in that direction. Not now

const EVERY := 0.25  ## seconds for a spoonful
const BITE := 1.42
const HOT_FROM := 3.1  ## so far away from the middle of the heap it gets warm

var earth: Earth
var ground: Underground
var may_dig := true
var may_hop := true
var walk := 4.4
var walk_and_dig := 3.0
var top := INF  ## he can't dig higher than this. The way is down
var bottom := -INF  ## and not any deeper, either. There is something he has to find first
var way := Vector2.RIGHT  ## where the spoon goes
var side := 1.0  ## 1 is right
var heat := 0.0
var steered := false  ## he has pressed a direction while digging
var tilt := 0.55  ## how far he turns towards us

var _wait := 0.0
var _swing := 0.0
var _rest := 9.0  ## seconds since the last spoonful
var _puff := 0.0
var _said := 0.0
var _hop := 0.0
var _coyote := 0.0
var _was_on_floor := true
var _fall := 0.0
var _step := 0.0


func _begin() -> void:
	hero.can.bow = false
	hero.model.position = Vector3.ZERO


func from_outside() -> bool:
	return true


func buttons(_delta: float, _wish: Vector3, _on_floor: bool) -> bool:
	return true


func face(right: bool) -> void:
	side = 1.0 if right else -1.0
	way = Vector2(side, 0)
	hero._facing = _yaw()


func _yaw() -> float:
	return -PI * 0.5 - tilt if side > 0.0 else PI * 0.5 + tilt


func moves_him(delta: float, wish: Vector3) -> bool:
	var stick := Vector2(wish.x, -wish.z) if hero.controllable else Vector2.ZERO
	var on_floor := hero.is_on_floor()
	var digs := may_dig and hero.controllable and Input.is_action_pressed("use")
	_rest += delta
	_said -= delta
	_hop -= delta
	_coyote = 0.12 if on_floor else _coyote - delta
	if absf(stick.x) > 0.25:
		side = signf(stick.x)
	_aim(stick)
	var v := hero.velocity
	var fast := (walk_and_dig if digs else walk) * hero.fast
	v.x = lerpf(v.x, stick.x * fast, 1.0 - exp(-(12.0 if on_floor else 5.0) * delta))
	v.z = clampf((Earth.WALK - hero.global_position.z) * 12.0, -6.0, 6.0)
	if hero.controllable and Input.is_action_just_pressed("jump"):
		_hop = 0.14
	if may_hop and _hop > 0.0 and _coyote > 0.0:
		_hop = 0.0
		_coyote = 0.0
		v.y = 8.0
		on_floor = false
		hero.model.squash(-0.22)
		Sfx.play("jump", 0.45, 0.8)
		Stats.add("jumps")
	elif on_floor and v.y <= 0.0:
		v.y = -2.0
	else:
		v.y = maxf(v.y - 24.0 * (1.4 if v.y < 0.0 else 1.0) * delta, -22.0)
	hero.velocity = v
	_fall = v.y
	hero.move_and_slide()
	if on_floor and absf(stick.x) > 0.3 and hero.is_on_wall():
		hero._step_up(Vector3(signf(stick.x), 0, 0))
	if digs:
		_dig(delta, stick)
	else:
		_wait = minf(_wait, 0.05)
	_get_hot(delta)
	_show(delta)
	return true


## Up is always a flight of stairs, he is not a mole.
func _aim(stick: Vector2) -> void:
	if stick.y > 0.4:
		way = Vector2(side, 1.0).normalized()
	elif stick.y < -0.4:
		way = Vector2(signf(stick.x) if absf(stick.x) > 0.3 else 0.0, -1.0).normalized()
	else:
		way = Vector2(side, 0.0)


func _dig(delta: float, stick: Vector2) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY
	var feet := Vector2(hero.global_position.x, hero.global_position.y)
	var at := feet + Vector2(side * 1.25, 1.10)
	var above := feet.y - 0.01
	if way.y > 0.3:
		at = feet + Vector2(side * 1.05, 1.78)
		above = feet.y + 0.35
	elif way.y < -0.3:
		at = feet + Vector2(0, 0.85) + way * 1.35
		above = -INF
	if stick.length() > 0.3:
		steered = true
	_swing = 1.0
	_rest = 0.0
	if at.y > top and way.y > 0.3 or at.y < bottom:
		refused.emit(at.y > top)
		return
	if earth.what_is_at(at) == Earth.AIR and earth.fullness(at, 1.2) < 0.02:
		return
	var got := earth.dig(at, BITE, above)
	if ground:
		ground.rub_out(at, BITE)
	var spot := Vector3(at.x, at.y, -1.6)
	if got.soil > 24:
		scooped.emit(at, got.soil)
		Stats.add("dug")
		VoxelBody.destroyed_total += got.soil
		var tone := earth.color_at(at + Vector2(randf_range(-0.8, 0.8), randf_range(-0.8, 0.8)))
		Debris.puff(spot, tone, clampi(got.soil / 90, 3, 9), 0.17, 3.0, Vector3(-way.x * 4.0, 3.4 - way.y * 2.0, 1.4))
		Sfx.play_at("dig", spot, 0.62, randf_range(0.92, 1.08))
		get_tree().call_group("camera_shaker", "shake", 0.06)
	elif got.hard > 20:
		_wait = EVERY * 1.7
		Debris.puff(spot, Color("fff0c0"), 4, 0.07, 4.0, Vector3(-way.x * 3.0, 3.0, 1.0))
		Sfx.play_at("clink", spot, 0.7, randf_range(0.8, 0.95))
		hero.model.squash(0.12)
		struck.emit(at)
	elif got.hot > 10:
		heat = maxf(heat, 0.9)


## In the middle of the heap it is seventy degrees.
func _get_hot(delta: float) -> void:
	var me := Vector2(hero.global_position.x, hero.global_position.y + 0.9)
	var near := INF
	for i in 12:  # is there something glowing around him?
		var a := TAU * i / 12.0
		for r: float in [1.1, 2.0, 2.9]:
			if r < near and earth.what_is_at(me + Vector2.from_angle(a) * r) == Earth.HOT:
				near = r
	if near < HOT_FROM:
		heat += delta * lerpf(0.75, 0.16, clampf((near - 1.0) / 2.0, 0.0, 1.0))
		_puff -= delta
		if _puff < 0.0:
			_puff = lerpf(0.30, 0.10, heat)
			Debris.puff(hero.global_position + Vector3(0, 1.5, 0.4), Color("f2ece4"), 2, 0.13, 0.9, Vector3.UP * 5.0)
			Sfx.play_at("sizzle", hero.global_position, 0.12 + 0.25 * heat, 1.2)
	else:
		heat = maxf(heat - delta * 0.7, 0.0)
	if heat >= 1.0:
		heat = 0.35
		var away := signf(me.x - Underground.HEART.x)
		if away == 0.0:
			away = -side
		hero.velocity = Vector3(away * 8.5, 7.5, 0)
		hero.model.set_mood(HeroModel.Mood.HURT, 0.8)
		hero.model.flash()
		hero.model.squash(0.35)
		Sfx.play("hurt", 0.8, 0.9)
		Debris.puff(hero.global_position + Vector3.UP, Color("ffae4a"), 12, 0.14, 4.0, Vector3.UP * 4.0)
		get_tree().call_group("camera_shaker", "shake", 0.4)
		burnt.emit()


func _show(delta: float) -> void:
	var m := hero.model
	var on_floor := hero.is_on_floor()
	if on_floor and not _was_on_floor and _fall < -6.0:
		m.squash(clampf(-_fall * 0.02, 0.1, 0.35))
		Sfx.play_at("land", hero.global_position, 0.25, 0.7)
	_was_on_floor = on_floor
	var turn := _yaw()
	if way.x == 0.0 and _rest < 0.4:  # straight down: he turns to us
		turn = (-PI * 0.5 - 1.15) if side > 0.0 else (PI * 0.5 + 1.15)
	hero._facing = lerp_angle(hero._facing, turn, 1.0 - exp(-12.0 * delta))
	m.rotation = Vector3(0.0, hero._facing, 0.0)
	m.visible = true
	m.move(absf(hero.velocity.x), on_floor)
	_swing = maxf(_swing - delta / (EVERY * 0.92), 0.0)
	if _rest < 2.6 and m.has_spoon:
		m.spoon_in_hand = true
		# In, and up again with something on it.
		var k := 1.0 - _swing
		var stab := sin(clampf(k / 0.45, 0.0, 1.0) * PI * 0.5) if k < 0.45 else 1.0 - smoothstep(0.45, 1.0, k)
		var ahead := maxf(absf(way.x), 0.25)
		var arm := Vector3(-0.15, way.y * 0.9 + lerpf(0.55, -0.35, stab), -ahead)
		m.pose.point[0] = arm.normalized() * lerpf(0.75, 1.0, stab)
		m.point_spoon(Vector3(0.0, way.y + lerpf(1.1, -0.45, stab), -ahead - 0.2))
		m.rotation.x = lerpf(0.0, -0.22, stab) if way.x != 0.0 else 0.0
	elif m.spoon_in_hand:
		m.spoon_in_hand = false
		m.pose.point[0] = Vector3.ZERO
	if on_floor and absf(hero.velocity.x) > 1.0:
		var gone := absf(hero.velocity.x) * delta
		Stats.add("walked", gone / HeroModel.HEIGHT)
		_step -= gone
		if _step < 0.0:
			_step = 1.7
			Sfx.play_at("land", hero.global_position, 0.09, 0.75)


## Everything he was carrying a moment ago is on his back again.
func put_away() -> void:
	_rest = 9.0
	_swing = 0.0
	hero.model.spoon_in_hand = false
	hero.model.pose.point[0] = Vector3.ZERO
	hero.model.rotation.x = 0.0
