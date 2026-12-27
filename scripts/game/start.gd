extends Node
## The very first scene. There is nothing in it: he is already running while the menu gets built.


func _ready() -> void:
	Controls.setup()
	await get_tree().process_frame
	Loading.go(get_tree(), "res://scenes/main.tscn", 0, true, true)
