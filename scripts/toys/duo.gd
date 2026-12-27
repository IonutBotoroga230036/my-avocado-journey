class_name Duo
extends Pocket
## The pocket again, but this time he is not alone. Whatever goes into his belly, the seed goes to
## the other half, and it comes back as soon as there is room for it.
##
## When there is nothing to put in, the same key is a high five. It costs nothing and it does nothing.

signal fived
signal let_go_of(what: PocketItem)  ## he does not have it any more, and it was his own idea

const WAIT := 0.45  ## seconds between letting go of something and getting the seed back

var other: OtherHalf
var together := true  ## off at the end of the chapter
var busy := false  ## somebody else needs the key right now

var _back := -1.0
var _five := 0.0
var _coming := false


func _begin() -> void:
	super()
	other = OtherHalf.new()
	other.hero = hero
	other.keeps_up = true
	add_child(other)
	other.appear(hero.global_position + Vector3(1.8, 0.1, 1.0), Vector3.ZERO)


func swap() -> void:
	if busy:
		return
	if nearest:
		take(nearest)
	elif inside:
		let_go()
	elif together and other.state != OtherHalf.State.GONE:
		_high_five()
	else:
		_reach_out()


func take(next: Node3D) -> void:
	if next == inside:
		return
	if next is PocketItem and hero.has_seed and together and other.state != OtherHalf.State.GONE:
		hero.has_seed = false
		hero.model.has_seed = false
		other.receive(hero.model.belly_position())
	_back = -1.0
	super(next)


func let_go() -> void:
	if inside == null:
		return
	var what := inside
	_spit_out(hero.facing() * 3.0 + Vector3.UP * 4.0)
	Sfx.play("cork", 0.5, 1.2)
	let_go_of.emit(what)


func _spit_out(way: Vector3) -> void:
	super(way)
	hero.model.panic = false  # he knows where it is
	_back = WAIT


func buttons(delta: float, wish: Vector3, on_floor: bool) -> bool:
	if other.holding and other.held_for > 0.3 and Input.is_action_just_pressed("call"):
		if inside:
			let_go()
		else:
			other.throw_back()
	return super(delta, wish, on_floor)


func _physics_process(delta: float) -> void:
	super(delta)
	if hero == null:
		return
	_five = maxf(_five - delta, 0.0)
	_back -= delta
	if inside == null and other.holding and _back <= 0.0 and other.held_for > WAIT and other.state != OtherHalf.State.GONE:
		other.throw_back()


## Close to the other half is close enough.
func better_aim(aim: Vector3) -> Vector3:
	if other.visible and not goals.any(func(g: Variant) -> bool: return is_instance_valid(g)):
		var eye := hero.camera_rig.camera
		var chest := other.global_position + Vector3.UP
		if (-eye.global_basis.z).angle_to(chest - eye.global_position) < deg_to_rad(7.0):
			return chest
	return super(aim)


# --- nothing in his hands ---------------------------------------------------------------------------

func _high_five() -> void:
	if _coming or _five > 0.0 or other.holding or not hero.is_on_floor() or not other.state in [OtherHalf.State.FOLLOW]:
		return
	_coming = true
	other._spot = hero.global_position + hero.facing() * 1.15
	other.leap(_clap)


func _clap() -> void:
	_coming = false
	_five = 0.9
	other._spot = Vector3.INF
	var way := other.global_position - hero.global_position
	hero._facing = atan2(-way.x, -way.z)
	other._facing = hero._facing + PI
	other._hands_off = 0.8
	for m: HeroModel in [hero.model, other.model]:
		m.pose.point[1] = Vector3(0.18, 0.95, -0.62)
		m.squash(-0.22)
		m.set_mood(HeroModel.Mood.HAPPY, 1.0)
	Sfx.play_at("clap", (hero.global_position + other.global_position) * 0.5 + Vector3.UP * 1.6, 1.0, 1.0)
	Debris.puff(hero.global_position + way * 0.5 + Vector3.UP * 1.9, Color("f08ca0"), 7, 0.09, 2.4, Vector3.UP * 2.5)
	Stats.add("fives")
	fived.emit()
	await get_tree().create_timer(0.42, false).timeout
	for m: HeroModel in [hero.model if hero else null, other.model]:
		if is_instance_valid(m):
			m.pose.point[1] = Vector3.ZERO


## He holds out his hand, and nobody takes it.
func _reach_out() -> void:
	if _five > 0.0 or not hero.is_on_floor():
		return
	_five = 1.7
	hero.model.pose.point[1] = Vector3(0.18, 0.95, -0.62)
	Stats.add("reached")
	await get_tree().create_timer(1.3, false).timeout
	if hero:
		hero.model.pose.point[1] = Vector3.ZERO
		hero.model.set_mood(HeroModel.Mood.WORRIED, 1.2)
