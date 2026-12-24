class_name Pocket
extends Toy
## The hole in his belly. When the seed is out, something else fits in there, and it changes what
## he can do. See pocket_magnet.gd, pocket_chili.gd, pocket_kernel.gd and pocket_ice.gd.
##
## The swap key puts in whatever lies next to him, and out comes what was in there before. He can
## not take the seed along, so every power means leaving it behind.

signal changed(what: PocketItem)
@warning_ignore("unused_signal")
signal popped  ## the kernel in his belly went off

const REACH := 2.7

var inside: PocketItem
var nearest: Node3D  ## what the swap key would put in right now: something for the pocket, or the seed
var fire: Flames
var last: PocketItem  ## what he had in there before, if it is something that comes back
var goals: Array[Node3D] = []  ## whoever aims close to one of these hits it

var _holder: Node3D  ## moves with his belly
var _shown: MeshInstance3D


func _begin() -> void:
	fire = Flames.new()
	add_child(fire)
	var skeleton := hero.model._skeleton
	var bone := BoneAttachment3D.new()
	bone.bone_name = "Spine1"
	skeleton.add_child(bone)
	_holder = Node3D.new()
	bone.add_child(_holder)
	_holder.transform = skeleton.get_bone_global_rest(skeleton.find_bone("Spine1")).affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(0.0, 3.05 - HeroModel.ARMATURE_HEIGHT, 0.30))
	_shown = MeshInstance3D.new()
	_shown.material_override = VoxelBody.MATERIAL
	_shown.visible = false
	_holder.add_child(_shown)


func take_away() -> void:
	if inside:
		_spit_out(Vector3.ZERO)
	_holder.get_parent().queue_free()
	super()


func fills_belly() -> bool:
	return inside != null


func _physics_process(delta: float) -> void:
	if hero == null:
		return
	nearest = _look_around()
	if inside:
		inside.power(delta)


func _look_around() -> Node3D:
	var middle := hero.global_position + Vector3.UP * 0.5
	var best: Node3D = null
	var gap := REACH
	for n: Node3D in get_tree().get_nodes_in_group(PocketItem.GROUP):
		var g := n.global_position.distance_to(middle)
		if n != inside and (n as PocketItem).is_there() and g < gap:
			gap = g
			best = n
	if inside and hero.seed_body.is_loose() and hero.seed_body.global_position.distance_to(middle) < gap + 0.6:
		best = hero.seed_body
	return best


func swap() -> void:
	if nearest == null:
		if inside:
			_spit_out(hero.facing() * 3.0 + Vector3.UP * 4.0)
			Sfx.play("cork", 0.5, 1.2)
		elif is_instance_valid(last) and last.is_there():
			last.come_back(self)
			Sfx.play("call", 0.7, 1.3)
		else:
			Sfx.play("tink", 0.4, 0.8)
		return
	take(nearest)


## Whatever is in there comes out, and this goes in.
func take(next: Node3D) -> void:
	if next == inside:
		return
	var way := next.global_position - hero.global_position
	way.y = 0.0
	way = way.normalized() * 2.4 + Vector3.UP * 4.5
	if inside:
		_spit_out(way)
	if next is Seed:
		hero._catch_seed()
		changed.emit(null)
		return
	if hero.has_seed:
		hero.has_seed = false
		hero.model.has_seed = false
		hero.seed_body.pop(hero.model.belly_position(), way)
		Stats.add("lost")
	put_in(next as PocketItem)


func put_in(what: PocketItem) -> void:
	inside = what
	if what.returns:
		last = what
	inside.go_in(self)
	hero.model.panic = false  # he left it there himself
	hero.model.squash(0.3)
	hero.model.set_mood(HeroModel.Mood.EFFORT, 0.25)
	_shown.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox(what.model), what.small / HeroModel.UNIT)
	_shown.rotation = what.turn
	_shown.position = Vector3(0, 0, what.sticks_out / HeroModel.UNIT)
	_shown.visible = true
	Sfx.play("cork", 0.8)
	Sfx.play("catch", 0.6, 0.9)
	changed.emit(what)


func _spit_out(way: Vector3) -> void:
	var old := inside
	inside = null
	_shown.visible = false
	as_he_was()
	old.go_out(hero.model.belly_position() + way.normalized() * 0.5, way)
	hero.model.panic = not hero.has_seed
	changed.emit(null)


## It used itself up in there.
func gone() -> void:
	if inside:
		_spit_out(Vector3.UP * 2.0)


## How big the thing in his belly is drawn: 1 is normal. A kernel that is about to pop is not.
func swell(by: float) -> void:
	_shown.scale = Vector3.ONE * by


func buttons(delta: float, wish: Vector3, on_floor: bool) -> bool:
	return inside != null and inside.buttons(delta, wish, on_floor)


func better_aim(aim: Vector3) -> Vector3:
	var eye := hero.camera_rig.camera
	for g in goals:
		if is_instance_valid(g):
			var to := g.global_position - eye.global_position
			var along := to.dot(-eye.global_basis.z)
			if along > 1.0 and (to + eye.global_basis.z * along).length() < 0.7 + along * 0.05:
				return g.global_position
	return aim


func eyes_aside() -> Vector3:
	return inside.eyes_aside() if inside else Vector3.ZERO


func moves_him(delta: float, wish: Vector3) -> bool:
	return inside != null and inside.moves_him(delta, wish)
