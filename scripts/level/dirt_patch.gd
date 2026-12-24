class_name DirtPatch
extends Node3D
## Powder on the tiles, or soil on the carpet. Whoever rolls through it takes some of it along.

const V := 0.13

var radius := 4.0
var color := Color.WHITE
var ready_to_use := false


static func pour(parent: Node3D, at: Vector3, how_wide: float, what: Color, heap := 0.5) -> DirtPatch:
	var p := DirtPatch.new()
	p.radius = how_wide
	p.color = what
	parent.add_child(p)
	p.global_position = at
	p._build(heap)
	return p


func covers(at: Vector3) -> bool:
	var to := at - global_position
	return ready_to_use and absf(to.y) < 1.8 and Vector2(to.x, to.z).length() < radius


## It does not fall all at once.
func _build(heap: float) -> void:
	var n := int(radius * 2.0 / V) + 1
	var high := maxi(2, int(heap / V) + 1)
	var pal := VoxelGrid.make_palette({1: _color8(color), 2: _color8(color.darkened(0.10)), 3: _color8(color.lightened(0.25))})
	var g := VoxelGrid.create(Vector3i(n, high, n), pal)
	var noise := FastNoiseLite.new()
	noise.seed = int(global_position.x * 7.0)
	noise.frequency = 0.07
	for z in n:
		for x in n:
			var d := Vector2(x - n * 0.5, z - n * 0.5).length() * V / radius
			var edge := d + 0.24 * noise.get_noise_2d(x, z)
			if edge > 0.86 and randf() < (edge - 0.86) * 7.0:
				continue
			var top := clampi(1 + int((high - 1) * (1.0 - smoothstep(0.0, 0.75, edge)) + 0.4 * noise.get_noise_2d(x * 3, z * 3)), 1, high)
			for y in top:
				g.cells[g.index(x, y, z)] = 1 if randf() < 0.72 else (2 if randf() < 0.5 else 3)
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(g, V, Vector3(-n * 0.5, 0, -n * 0.5) * V)
	mi.material_override = VoxelBody.MATERIAL
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = 0.015
	add_child(mi)
	mi.scale = Vector3(0.05, 0.05, 0.05)
	create_tween().tween_property(mi, "scale", Vector3.ONE, 1.1).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(0.7, false).timeout.connect(func() -> void: ready_to_use = true)


static func _color8(c: Color) -> Color:
	return Color8(c.r8, c.g8, c.b8)
