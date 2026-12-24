class_name Hug
extends Toy
## Somebody to roll with. The swap key is a hug, and the same key lets go again.
##
## Apart they can pass the seed: throw it at the other half and it catches, call and it comes back.

signal changed(together: bool)

const CHARGE := 1.1  ## seconds between two dashes

var other: OtherHalf
var ball: HugBall

var may_hug := true  ## not while the other half is busy
var dirt := Color.WHITE
var dirty := 0.0  ## how much of what they rolled through still sticks to them
var rolled := 0.0  ## how far

var _coming := false
var _wait := 0.0
var _far := 7.0  ## how far away the camera was before


func _begin() -> void:
	ball = HugBall.new()
	add_child(ball)
	other = OtherHalf.new()
	other.hero = hero
	add_child(other)
	other.appear(hero.global_position + Vector3(1.8, 0.1, 1.0), Vector3.ZERO)
	_far = hero.camera_rig.distance


func take_away() -> void:
	if ball.rolling:
		_part()
	hero.camera_rig.distance = _far
	super()


func together() -> bool:
	return ball.rolling


func swap() -> void:
	if ball.rolling:
		_part()
	elif not _coming and hero._climb <= 0.0 and may_hug and other.state in [OtherHalf.State.FOLLOW, OtherHalf.State.LEAP]:
		_coming = true
		other.leap(_meet)


## Somebody drives into them, and both let go.
func break_up(push: Vector3) -> void:
	if not ball.rolling:
		return
	_part()
	hero.velocity = push
	other.velocity = Vector3(-push.x, push.y, -push.z) * 0.8


## What they look like now. The ball and the two of them are not the same models.
func set_dirt(what: Color, amount: float) -> void:
	dirt = what
	dirty = amount
	for h: HeroModel in [hero.model, other.model, ball.one, ball.two]:
		h.set_dust(what, amount * 0.62)


func _meet() -> void:
	_coming = false
	var way := hero.facing()
	if other.holding:  # it brings the seed along
		other.holding = false
		other.model.has_seed = false
		hero._catch_seed()
	hero.model.visible = false
	hero.collision_layer = 0
	hero.collision_mask = 0
	other.vanish()
	ball.go(hero.global_position + Vector3.UP * 1.02, hero.velocity + way * 2.0 + Vector3.UP * 4.0, atan2(-way.x, -way.z) + PI * 0.5)
	Sfx.play("squish", 0.9, 0.9)
	Sfx.play("heart", 1.0)
	Debris.puff(ball.global_position + Vector3.UP, Color("f08ca0"), 7, 0.10, 2.2, Vector3.UP * 3.0)
	changed.emit(true)


func _part() -> void:
	var speed := ball.linear_velocity
	var at := ball.global_position
	ball.stop()
	var aside := hero.camera_rig.forward().cross(Vector3.UP)
	hero.collision_layer = 0b100
	hero.collision_mask = Avocado.MASK
	hero.model.visible = true
	hero.place(at + Vector3.DOWN * 0.82, hero.camera_rig.yaw)
	hero.velocity = speed * 0.55 - aside * 2.5 + Vector3.UP * 6.0
	hero.model.squash(-0.3)
	other.appear(at + Vector3.DOWN * 0.82, speed * 0.55 + aside * 4.0 + Vector3.UP * 6.5)
	Sfx.play("cork", 0.6, 1.2)
	changed.emit(false)


## A rolling head is nothing for sensitive stomachs.
func from_outside() -> bool:
	return ball.rolling


## Close to the other half is close enough.
func better_aim(aim: Vector3) -> Vector3:
	if not other.visible:
		return aim
	var eye := hero.camera_rig.camera
	var chest := other.global_position + Vector3.UP * 1.0
	return chest if (-eye.global_basis.z).angle_to(chest - eye.global_position) < deg_to_rad(12.0) else aim


func moves_him(delta: float, wish: Vector3) -> bool:
	if not ball.rolling:
		return false
	ball.drive(delta, wish)
	var turn := Vector2(ball.linear_velocity.x, ball.linear_velocity.z).length() * delta
	rolled += turn
	Stats.add("rolled", turn / HeroModel.HEIGHT)
	ball.one.has_seed = hero.has_seed
	hero.velocity = ball.linear_velocity
	hero.global_position = ball.global_position + Vector3.DOWN * 0.85
	return true


func buttons(delta: float, wish: Vector3, _on_floor: bool) -> bool:
	_wait -= delta
	if not ball.rolling:
		if other.holding and other.held_for > 0.3 and (Input.is_action_pressed("call") or (other.helpful and other.held_for > 0.9)):
			other.throw_back()
		return false
	if Input.is_action_just_pressed("jump") and ball.jump():
		Sfx.play("jump", 0.8, 0.7)
	if Input.is_action_just_pressed("dash") and _wait <= 0.0:
		_wait = CHARGE
		ball.dash(wish.normalized() if wish.length() > 0.2 else hero.camera_rig.forward())
		Sfx.play("dash", 1.0, 0.8)
	if (Input.is_action_just_pressed("slam") or Input.is_action_just_pressed("alt")) and not ball.on_ground():
		ball.linear_velocity = Vector3(ball.linear_velocity.x * 0.4, -34.0, ball.linear_velocity.z * 0.4)
		Sfx.play("whoosh", 0.8, 0.8)
	return true


func _process(delta: float) -> void:
	if hero == null:
		return
	var want := _far
	if ball.rolling:
		want = 8.4 + clampf(ball.linear_velocity.length() / 12.0, 0.0, 2.0)
	hero.camera_rig.distance = lerpf(hero.camera_rig.distance, want, 1.0 - exp(-3.0 * delta))
	hero.camera_rig.rush = move_toward(hero.camera_rig.rush, 1.0 if ball.rolling and ball.linear_velocity.length() > 15.0 else 0.0, delta * 3.0)
