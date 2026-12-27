class_name RecipeCard
extends Node3D
## Grandma's guacamole, on a card that leans against the tiles. Mom ticks things off.

const V := 0.16

var ticked := {}
var _ticks: Array[MeshInstance3D] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var g := VoxelGrid.load_vox("res://assets/props/counter/recipe.vox")
	var paper := MeshInstance3D.new()
	paper.mesh = VoxelMesher.whole_mesh(g, V, Vector3(-g.nx * 0.5, 0, 0) * V)
	paper.material_override = VoxelBody.MATERIAL
	add_child(paper)
	rotation.x = -0.10
	var wide := g.nx * V
	var y := g.ny * V - 1.35
	for i in Story.RECIPE.size():
		var l := Label3D.new()
		l.font = Ui.bold() if i == 0 else Hud.FONT
		l.text = tr(Story.RECIPE[i])
		l.font_size = 64
		l.pixel_size = 0.0215 if i == 0 else 0.0195
		l.outline_size = 0
		l.modulate = Color(1.0, 0.97, 0.88) if i == 0 else Color(0.20, 0.22, 0.42)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if i == 0 else HORIZONTAL_ALIGNMENT_LEFT
		l.shaded = true
		l.double_sided = false
		l.position = Vector3(0.0 if i == 0 else -wide * 0.5 + 2.1, y, g.nz * V + 0.03)
		if i == 0:
			l.pixel_size = minf(l.pixel_size, (wide - 0.8) / maxf(Ui.bold().get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x, 1.0))
		else:
			l.pixel_size = minf(l.pixel_size, (wide - 2.6) / maxf(Hud.FONT.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x, 1.0))
			l.offset.x = Hud.FONT.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * 0.5
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_box(Vector3(-wide * 0.5 + 1.15, y, g.nz * V + 0.02), Vector3(0.95, 0.95, 0.03), Color(0.55, 0.58, 0.72))
			_box(Vector3(-wide * 0.5 + 1.15, y, g.nz * V + 0.04), Vector3(0.72, 0.72, 0.03), Color(0.99, 0.97, 0.90))
			_ticks.append(_tick_mark(Vector3(-wide * 0.5 + 1.15, y, g.nz * V + 0.09)))
		add_child(l)
		y -= 1.95 if i == 0 else 1.52


func _box(at: Vector3, size: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	box.material = mat
	mi.mesh = box
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _tick_mark(at: Vector3) -> MeshInstance3D:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in [[Vector3(-0.42, 0.06, 0), Vector3(-0.08, -0.34, 0)], [Vector3(-0.12, -0.36, 0), Vector3(0.66, 0.72, 0)]]:
		var a: Vector3 = part[0]
		var b: Vector3 = part[1]
		var side := Vector3(-(b - a).y, (b - a).x, 0).normalized() * 0.115
		for p: Vector3 in [a - side, b - side, b + side, a - side, b + side, a + side]:
			im.surface_set_normal(Vector3.BACK)
			im.surface_add_vertex(p)
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.80, 0.16, 0.12)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.position = at
	mi.visible = false
	add_child(mi)
	return mi


## `which` counts from 1, like the lines on the card.
func tick(which: int, quietly := false) -> void:
	ticked[which] = true
	var mark := _ticks[which - 1]
	mark.visible = true
	if quietly:
		return
	Sfx.play_at("crinkle", mark.global_position, 0.8, 1.6)
	create_tween().tween_property(mark, "scale", Vector3.ONE, 0.25).from(Vector3.ONE * 2.2).set_trans(Tween.TRANS_BACK)


func line(which: int) -> Vector3:
	return _ticks[which - 1].global_position
