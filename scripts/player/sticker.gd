class_name Sticker
extends RefCounted
## The little sticker every avocado in a shop has. His has a name on it.
##
## picture() paints one, patch() bends it around his back.

const SIZE := Vector2i(384, 256)

## Every look: rim, middle, letters, small line above, small line below.
## The first one is what he starts with, the others are hidden in the game.
const LOOKS := {
	"plain": [Color("f7f3e4"), Color("2f6b2c"), Color("fdf7e2"), "HASS AVOCADO", "#4046"],
}


## A texture that draws itself once. `keeper` is any node in the scene, it owns the little stage.
static func picture(keeper: Node, name: String, look := "plain") -> Texture2D:
	var stage := SubViewport.new()
	stage.size = SIZE
	stage.transparent_bg = true
	stage.disable_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ONCE
	var c := Control.new()
	c.size = Vector2(SIZE)
	c.draw.connect(paint.bind(c, name, look, Vector2(SIZE)))
	stage.add_child(c)
	keeper.add_child(stage)
	return stage.get_texture()


## Paints the sticker onto any control, as big as `size`.
static func paint(c: Control, name: String, look: String, size: Vector2) -> void:
	var l: Array = LOOKS.get(look, LOOKS.plain)
	var k := size.x / 384.0
	c.draw_set_transform(size * 0.5, 0.0, Vector2(1.48, 1.0))
	c.draw_circle(Vector2.ZERO, 124.0 * k, Color(0, 0, 0, 0.25))
	c.draw_circle(Vector2.ZERO, 121.0 * k, l[0])
	c.draw_circle(Vector2.ZERO, 108.0 * k, l[1])
	c.draw_set_transform(Vector2.ZERO)
	c.draw_rect(Rect2(size.x * 0.5 - 165 * k, size.y * 0.5 - 38 * k, 330 * k, 76 * k), l[0])
	var big := Ui.bold()
	var points := 76
	while points > 20 and big.get_string_size(name, HORIZONTAL_ALIGNMENT_CENTER, -1, int(points * k)).x > 312.0 * k:
		points -= 2
	c.draw_string(big, Vector2(0, size.y * 0.5 + points * 0.34 * k), name, HORIZONTAL_ALIGNMENT_CENTER, size.x, int(points * k), l[1])
	c.draw_string(big, Vector2(0, size.y * 0.5 - 56 * k), l[3], HORIZONTAL_ALIGNMENT_CENTER, size.x, int(25 * k), l[2])
	c.draw_string(big, Vector2(0, size.y * 0.5 + 80 * k), l[4], HORIZONTAL_ALIGNMENT_CENTER, size.x, int(30 * k), l[2])


## A mesh that lies on the back of a voxel body like paper. `middle` and `size` in voxels.
static func patch(g: VoxelGrid, voxel: float, origin: Vector3, middle: Vector2, size: Vector2) -> ArrayMesh:
	var nx := 13
	var ny := 9
	var deep := []
	for j in ny:
		for i in nx:
			var x := clampi(roundi(middle.x + (float(i) / (nx - 1) - 0.5) * size.x), 0, g.nx - 1)
			var y := clampi(roundi(middle.y + (float(j) / (ny - 1) - 0.5) * size.y), 0, g.ny - 1)
			var z := 0
			while z < g.nz and g.cells[g.index(x, y, z)] == 0:
				z += 1
			deep.append(float(mini(z, g.nz)))
	for turn in 3:  # paper does not follow every step of the voxels
		var soft := deep.duplicate()
		for j in ny:
			for i in nx:
				var sum := 0.0
				var n := 0
				for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if i + d.x >= 0 and i + d.x < nx and j + d.y >= 0 and j + d.y < ny:
						sum += deep[(j + d.y) * nx + i + d.x]
						n += 1
				soft[j * nx + i] = sum / n
		deep = soft
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ny:
		for i in nx:
			var u := float(i) / (nx - 1)
			var v := float(j) / (ny - 1)
			st.set_uv(Vector2(1.0 - u, 1.0 - v))  # seen from behind
			st.set_normal(Vector3(0, 0, -1))
			st.add_vertex(origin + Vector3(middle.x + (u - 0.5) * size.x + 0.5, middle.y + (v - 0.5) * size.y + 0.5, float(deep[j * nx + i]) - 1.35) * voxel)
	for j in ny - 1:
		for i in nx - 1:
			var a := j * nx + i
			for n: int in [a, a + 1, a + nx + 1, a, a + nx + 1, a + nx]:
				st.add_index(n)
	st.generate_normals()
	return st.commit()
