class_name PocketIce
extends PocketItem
## An ice cube. He stays fresh, he is fast, and he has no brakes. Anything small gets bowled over,
## and at full speed he goes through things. Until it has melted.

const MELTS := 20.0
const FAST := 1.75

var melts := true  ## not while the tap is running
var _left := MELTS
var _before := Vector3.ZERO  ## how fast he was before he hit something
var _trail := 0.0
var _bump := 0.0


func _init() -> void:
	title = "Ice cube"
	model = "res://assets/props/toys/cube.vox"
	small = 0.021
	big = 0.032
	turn = Vector3(0.15, 0.4, 0.1)
	sticks_out = 0.10
	keys = ["Run, and try to stop", "{dash} Faster. It adds up"]


func _start() -> void:
	_left = MELTS
	hero.icy = true
	hero.fast = FAST


func meter() -> float:
	return _left / MELTS if melts else -1.0


func meter_name() -> String:
	return "ice left"


func power(delta: float) -> void:
	if melts:
		_left -= delta
	_bump -= delta
	pocket.swell(lerpf(0.45, 1.0, clampf(_left / MELTS, 0.0, 1.0)))
	var flat := Vector3(hero.velocity.x, 0, hero.velocity.z)
	if _bump <= 0.0 and _before.length() > 7.0:
		_bowl(_before)
	_before = flat
	_trail -= flat.length() * delta
	if hero.is_on_floor() and _trail <= 0.0:
		_trail = 0.7
		Debris.puff(hero.global_position + Vector3.UP * 0.05, Color("dff2fb"), 2, 0.07, 1.2, -flat * 0.15)
	if _left <= 0.0:
		Debris.puff(hero.model.belly_position(), Color("9fd4ee"), 16, 0.08, 2.0)
		Sfx.play("drip", 1.0)
		use_up()


## Knocks over what he slides into.
func _bowl(speed: Vector3) -> void:
	for i in hero.get_slide_collision_count():
		var hit := hero.get_slide_collision(i)
		var b := hit.get_collider() as VoxelBody
		if b == null or absf(hit.get_normal().y) > 0.6 or speed.normalized().dot(-hit.get_normal()) < 0.3:
			continue
		_bump = 0.12
		var at := hit.get_position()
		if speed.length() > 12.5 and b.anchor != VoxelBody.Anchor.ROOM:
			VoxelBody.blast(hero.get_tree(), at + speed.normalized() * 0.4, 1.25, speed * 0.6, false, 9.0)
			hero.velocity = speed * 0.72 + Vector3.UP * hero.velocity.y
			hero.get_tree().call_group("camera_shaker", "shake", 0.3)
		elif b.anchor == VoxelBody.Anchor.LOOSE and not b.freeze:
			b.sleeping = false
			b.apply_impulse((speed + Vector3.UP * 3.0) * minf(b.mass, 14.0) * 0.8, at - b.global_position)
			Sfx.play_at(b.kind, at, 0.6)
			hero.velocity = speed * 0.8 + Vector3.UP * hero.velocity.y
		else:
			hero.velocity = speed.bounce(hit.get_normal()) * 0.55
			Sfx.play_at("seed_hit", at, 0.7)
			hero.model.squash(0.25)
		return
