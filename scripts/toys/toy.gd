class_name Toy
extends Node3D
## Something new he can do: a magnet in his belly, somebody to roll with, a cat to sit on.
##
## Every chapter gives him one toy and takes it away again at the end. The avocado asks his toy on
## every physics tick, and whatever the toy does not want stays the way it always was. So a new toy
## is a new script in this folder, and nothing in avocado.gd has to change.
##
## To hand it over:  MyToy.new().give(hero)

var hero: Avocado


func _init() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func give(to: Avocado) -> void:
	if to.toy:
		to.toy.take_away()
	hero = to
	hero.toy = self
	if get_parent() == null:
		hero.get_parent().add_child(self)
	hero.tree_exiting.connect(func() -> void: hero = null)
	_begin()


## He has it now.
func _begin() -> void:
	pass


## And this is how he loses it.
func take_away() -> void:
	if hero:
		hero.toy = null
		as_he_was()
	queue_free()


## Takes back everything a toy may have changed about him.
func as_he_was() -> void:
	hero.fast = 1.0
	hero.icy = false
	hero.fall_limit = 40.0
	hero.arms_up = false
	hero.model.position = Vector3.ZERO
	hero.model.rotation.z = 0.0


## His buttons, before he reads them himself. True when there is nothing left for him to read.
func buttons(_delta: float, _wish: Vector3, _on_floor: bool) -> bool:
	return false


## True when the toy has done all the moving for this tick: he rides, he rolls, he sticks to a wall.
func moves_him(_delta: float, _wish: Vector3) -> bool:
	return false


## The key that switches between seed and bow in the first two chapters.
func swap() -> void:
	pass


## Where he throws the seed. A toy can help a little.
func better_aim(aim: Vector3) -> Vector3:
	return aim


## True while this only works when he is seen from the outside: he rolls, he tumbles.
func from_outside() -> bool:
	return false


## Moves his eyes away from what he sticks to.
func eyes_aside() -> Vector3:
	return Vector3.ZERO


## True when there is no room for the seed.
func fills_belly() -> bool:
	return false
