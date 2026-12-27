@tool
class_name VoxelProp
extends Node3D
## Put one of these in a level to place a destructible object.
##
## Drag it around in the editor like any other node. When the game starts the level
## replaces it with a real VoxelBody. The node sits where the object is attached:
## on the floor for FLOOR, at the ceiling for CEILING, against the wall for BACK.

const PIVOT := {
	VoxelBody.Anchor.FLOOR: Vector3(0.5, 0.0, 0.5),
	VoxelBody.Anchor.CEILING: Vector3(0.5, 1.0, 0.5),
	VoxelBody.Anchor.BACK: Vector3(0.5, 0.5, 0.0),
	VoxelBody.Anchor.LOOSE: Vector3(0.5, 0.0, 0.5),
	VoxelBody.Anchor.ROOM: Vector3(0.5, 0.0, 0.5),
}
const ROUND := ["counter/onion_half", "counter/bowl"]  ## here he has to be able to walk on every single voxel

@export_file("*.vox") var model := "":
	set(value):
		model = value
		_preview()
## Size of one voxel. 0.24 for furniture, 0.16 for small things.
@export_range(0.05, 0.5, 0.001) var voxel_size := 0.24:
	set(value):
		voxel_size = value
		_preview()
## FLOOR, CEILING and BACK stay put until their support is shot away. LOOSE can be knocked over right away.
@export var anchor := VoxelBody.Anchor.FLOOR:
	set(value):
		anchor = value
		_preview()
## 2 means craters are half as wide.
@export_range(0.5, 4.0, 0.05) var toughness := 1.0
## Solid enough to make a pouncing cat dizzy.
@export var heavy := false
@export_enum("wood", "metal", "glass", "paper", "plant", "stone") var sound := "wood"
@export_enum("none", "lime") var loot := "none"
## jelly bounces, butter slides, eggs crack under his feet, soft things swallow every sound.
@export_enum("none", "jelly", "butter", "egg", "soft", "crisps", "squeak") var surface := "none"


func _ready() -> void:
	_preview()


func _preview() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	for c in get_children(true):
		if c.name.begins_with("Preview"):
			c.free()
	if model == "" or not FileAccess.file_exists(model):
		return
	var g := VoxelGrid.load_vox(model)
	var mi := MeshInstance3D.new()
	mi.name = "Preview"
	mi.mesh = VoxelMesher.whole_mesh(g, voxel_size, -Vector3(g.nx, g.ny, g.nz) * voxel_size * PIVOT[anchor])
	mi.material_override = load("res://shaders/voxel_material.tres")
	add_child(mi, false, Node.INTERNAL_MODE_BACK)


## Makes the real thing.
func build() -> VoxelBody:
	var b := VoxelBody.new()
	b.name = name
	b.toughness = toughness
	b.heavy = heavy
	b.kind = sound
	b.loot = "" if loot == "none" else loot
	b.surface = "" if surface == "none" else surface
	b.exact = model.trim_prefix("res://assets/props/").trim_suffix(".vox") in ROUND
	b.setup(VoxelGrid.load_vox(model).duplicate_grid(), voxel_size, anchor, PIVOT[anchor])
	b.transform = global_transform.orthonormalized()
	return b
