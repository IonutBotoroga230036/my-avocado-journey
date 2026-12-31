class_name LostThing
extends Node3D
## Whatever goes missing in a house has to be somewhere. One can see it in the wall, and whoever digs
## there gets it back.

signal found(line: String)

var hero: Avocado
var line := ""
var model := ""
var size := 0.08
var turn := Vector3.ZERO

var _what: MeshInstance3D
var _time := randf() * 5.0
var _next := randf_range(1.0, 4.0)
var _taken := -1.0
var _from := Vector3.ZERO


static func hide_at(parent: Node, who: Avocado, what: String, big: float, at: Vector2, says: String, turned := Vector3.ZERO) -> LostThing:
	var t := LostThing.new()
	t.hero = who
	t.model = what
	t.size = big
	t.line = says
	t.turn = turned
	t.position = Vector3(at.x, at.y, -0.42)
	parent.add_child(t)
	return t


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_what = MeshInstance3D.new()
	_what.mesh = VoxelMesher.model("res://assets/props/%s.vox" % model, size)
	_what.material_override = VoxelBody.PROP_MATERIAL
	_what.rotation = turn
	add_child(_what)


func _process(delta: float) -> void:
	_time += delta
	if _taken < 0.0:
		_next -= delta
		if _next < 0.0:  # something glitters there
			_next = randf_range(2.6, 5.0)
			Debris.puff(global_position + Vector3(randf_range(-0.4, 0.4), 0.4, 0.5), Color(1.6, 1.4, 0.8), 1, 0.09, 0.4, Vector3.UP * 0.6)
		var to := hero.global_position + Vector3.UP * 0.9 - global_position
		if hero.controllable and Vector2(to.x, to.y).length() < 1.9:
			_taken = 0.0
			_from = global_position
			Sfx.play("pop", 0.7, 1.1)
			Sfx.play("ding", 0.4, 1.2)
			Stats.add("found")
			hero.model.squash(-0.22)
			hero.model.set_mood(HeroModel.Mood.HAPPY, 1.5)
			found.emit(line)
		return
	# Over his head, so that everybody can have a look at it.
	_taken += delta
	var up := smoothstep(0.0, 0.35, _taken)
	global_position = _from.lerp(hero.global_position + Vector3(0, 2.7, 0.7), up)
	_what.rotation = turn.lerp(Vector3.ZERO, up) + Vector3(0, _taken * 2.4, 0)
	_what.scale = Vector3.ONE * (1.0 + 0.25 * sin(minf(_taken * 6.0, PI))) * (1.0 - smoothstep(2.2, 2.6, _taken))
	if _taken > 2.6:
		queue_free()
