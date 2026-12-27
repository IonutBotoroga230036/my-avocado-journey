class_name PocketSalt
extends PocketItem
## A grain of coarse salt, as big as his belly. It makes him so heavy that no wind can lift him, and
## it is the hardest thing on this counter. Almost.

func _init() -> void:
	title = "Salt"
	model = "res://assets/props/counter/salt_rock.vox"
	small = 0.056
	big = 0.115
	turn = Vector3(0.2, 0.5, 0.1)
	sticks_out = 0.10
	keys = ["{swap} Let the wind take it"]


func _start() -> void:
	hero.fast = 0.92
