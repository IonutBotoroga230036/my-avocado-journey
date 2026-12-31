class_name Sticker
extends RefCounted
## The little sticker every avocado in a shop has. His has a name on it.
##
## picture() paints one, patch() bends it around his back.

const SIZE := Vector2i(384, 256)

## Every look: rim, middle and letters, the small line above and below his name, something to
## wear, and a hint where it is hidden. The first one is what he starts with.
const LOOKS := {
	"plain": {"colors": [Color("f7f3e4"), Color("2f6b2c"), Color("fdf7e2")], "top": "HASS AVOCADO", "bottom": "#4046", "hat": "", "where": "This is how they sell them."},
	"bio": {"colors": [Color("e9f6d2"), Color("5b9a34"), Color("f8ffe6")], "top": "100% ORGANIC", "bottom": "#94046", "hat": "sprout", "where": "The Fridge. Look behind you."},
	"free": {"colors": [Color("fff3d6"), Color("d9822b"), Color("fff8e4")], "top": "FREE RANGE", "bottom": "NEVER IN A CAGE", "hat": "shell", "where": "The Fridge. One bottle of milk stands apart from the others."},
	"sale": {"colors": [Color("ffe24a"), Color("d3302b"), Color("fff2a8")], "top": "REDUCED", "bottom": "- 50 %", "hat": "paper", "where": "The Fridge. Dad keeps something in his leftovers."},
	"sweet": {"colors": [Color("ffe6f0"), Color("e06aa0"), Color("fff4f9")], "top": "EXTRA SWEET", "bottom": "MAY CONTAIN NUTS", "hat": "cherry", "where": "The Fridge. There is something in the cake."},
	"chef": {"colors": [Color("e8c35a"), Color("26262c"), Color("f3dc94")], "top": "CHEF'S CHOICE", "bottom": "SERVES ONE", "hat": "chef", "where": "The Fridge. The broccoli at dinner has the best view."},
	"made": {"colors": [Color("f3e3c4"), Color("3a6ea8"), Color("fff6e2")], "top": "HANDMADE", "bottom": "WITH LOVE", "hat": "thimble", "where": "The Fridge. Behind the biggest yarn in the biscuit tin."},
	"frozen": {"colors": [Color("eafaff"), Color("3f9fd6"), Color("f2fcff")], "top": "KEEP FROZEN", "bottom": "BELOW -18", "hat": "bobble", "where": "The Fridge. Go into the freezer and do nothing at all."},
	"top": {"colors": [Color("f4d77a"), Color("6c3f96"), Color("fbeaad")], "top": "TOP SHELF", "bottom": "PREMIUM", "hat": "crown", "where": "The Fridge. On the most expensive thing in it."},
	"lemon": {"colors": [Color("fff7b0"), Color("e0b21c"), Color("fffce0")], "top": "NOT A LEMON", "bottom": "PROMISE", "hat": "peel", "where": "The Fridge. Annoy somebody who is ninety days old."},
	"ninja": {"colors": [Color("b9bdcc"), Color("17171d"), Color("dfe2f0")], "top": "NEVER SEEN", "bottom": "BY ANYBODY", "hat": "headband", "where": "The Kitchen. Take the tag, and give the cat no reason to open an eye."},
	"high": {"colors": [Color("dcefff"), Color("e3532f"), Color("fff5ea")], "top": "HIGH QUALITY", "bottom": "HANDLE WITH CARE", "hat": "propeller", "where": "The Kitchen. Closer to the ceiling than to the floor."},
	"cat": {"colors": [Color("f4c9d2"), Color("4c4a5e"), Color("fff0f3")], "top": "CAT APPROVED", "bottom": "9 OUT OF 10", "hat": "ears", "where": "The Kitchen. Its second favourite place."},
	"lost": {"colors": [Color("d8cfc0"), Color("8a4b35"), Color("fff1dc")], "top": "LOST PROPERTY", "bottom": "NO REFUNDS", "hat": "cap", "where": "The Kitchen. You only find this one if you lose."},
	"toy": {"colors": [Color("fbe7b8"), Color("2c6fb7"), Color("fff6dc")], "top": "NOT A TOY", "bottom": "AGES 3 AND UP", "hat": "block", "where": "The Kid's Room. Under a word he knows very well."},
	"song": {"colors": [Color("ffe08a"), Color("b3263a"), Color("fff1c4")], "top": "NUMBER ONE HIT", "bottom": "SING ALONG", "hat": "headphones", "where": "The Kid's Room. Four keys, and everybody in this house knows them."},
	"space": {"colors": [Color("e8ecff"), Color("1f2a5c"), Color("ffe58a")], "top": "READY FOR LAUNCH", "bottom": "ONE WAY", "hat": "rocket", "where": "The Kid's Room. Somewhere between the planets."},
	"corn": {"colors": [Color("fff4cf"), Color("d8452f"), Color("fff9e6")], "top": "FRESHLY POPPED", "bottom": "MAY BE HOT", "hat": "popcorn", "where": "The Kid's Room. At the bottom of the bag. It is always at the bottom."},
	"sock": {"colors": [Color("dfe9f2"), Color("3e6f9e"), Color("ffffff")], "top": "ONE OF A PAIR", "bottom": "STILL LOOKING", "hat": "sock", "where": "The Kid's Room. Where every second sock goes."},
	"strike": {"colors": [Color("fff0d0"), Color("c8332f"), Color("fffaf0")], "top": "STRIKE!", "bottom": "SIX IN ONE GO", "hat": "pin", "where": "The Other Half. There are six of them, and one of you."},
	"bath": {"colors": [Color("e2f5fa"), Color("2f8aa6"), Color("ffffff")], "top": "WATERPROOF", "bottom": "WASH BEFORE USE", "hat": "shower", "where": "The Other Half. High above the smallest seat in the house."},
	"duck": {"colors": [Color("fff4b8"), Color("e08a1e"), Color("fffbe2")], "top": "UNSINKABLE", "bottom": "DO NOT EAT", "hat": "ducky", "where": "The Other Half. In the corner where the soap goes when nobody looks."},
	"mail": {"colors": [Color("f2ead6"), Color("2c4880"), Color("ffffff")], "top": "RETURN TO SENDER", "bottom": "NO SUCH FRUIT", "hat": "post", "where": "The Other Half. Somebody should open the mail."},
	"dust": {"colors": [Color("dedad6"), Color("5b5754"), Color("f4f2f0")], "top": "ALLERGY FREE", "bottom": "MAY CONTAIN DUST", "hat": "fluff", "where": "The Other Half. You only find this one if he finds you first."},
	"tears": {"colors": [Color("eaf6fb"), Color("6a4a8c"), Color("ffffff")], "top": "TEAR FREE", "bottom": "ALMOST", "hat": "goggles", "where": "Guacamole. On top of what makes everybody cry."},
	"wash": {"colors": [Color("e6f4ff"), Color("2d7fb8"), Color("ffffff")], "top": "WASH WELL", "bottom": "NO SOAP PLEASE", "hat": "foam", "where": "Guacamole. Behind the tap, where it drips."},
	"fire": {"colors": [Color("ffe2a0"), Color("c4261c"), Color("fff0c8")], "top": "EXTRA HOT", "bottom": "HAVE MILK READY", "hat": "flame", "where": "Guacamole. High up in the flames at the back."},
	"bread": {"colors": [Color("f6e4c0"), Color("93562a"), Color("fff6e0")], "top": "A DAY OLD", "bottom": "STILL GOOD", "hat": "loaf", "where": "Guacamole. You only find this one when you have gone too brown for dinner."},
	"half": {"colors": [Color("e4edc0"), Color("40622c"), Color("f8fbe6")], "top": "ONE OF TWO", "bottom": "BETTER TOGETHER", "hat": "other", "where": "Guacamole. Stay a little longer."},
	"gnome": {"colors": [Color("e6f0d8"), Color("b8352c"), Color("fff4ec")], "top": "GARDEN SIZE", "bottom": "DOES NOT MOVE", "hat": "gnome", "where": "The Garden. Where somebody used to stand."},
	"night": {"colors": [Color("dfe4ff"), Color("20265a"), Color("ffeeb0")], "top": "BEST AT NIGHT", "bottom": "GLOWS A LITTLE", "hat": "moon", "where": "The Garden. The corner that is furthest away from all the lights."},
	"slow": {"colors": [Color("f6e6cc"), Color("8a5330"), Color("fff7ea")], "top": "SLOW FOOD", "bottom": "NO RUSH", "hat": "snail", "where": "The Garden. Sit down next to somebody who is in a hurry."},
	"acorn": {"colors": [Color("eee0c0"), Color("6e5a2c"), Color("fff8e2")], "top": "ADD WATER", "bottom": "WAIT 80 YEARS", "hat": "cupule", "where": "The Garden. Nobody is at home, but the door is round."},
	"bauble": {"colors": [Color("ffe6ea"), Color("c22a44"), Color("fff0c4")], "top": "NOT AN EGG", "bottom": "WE ARE SURE", "hat": "bauble", "where": "The Garden. You only find this one where everything goes that did not hatch."},
	"feather": {"colors": [Color("e8ecf6"), Color("2c3148"), Color("ffffff")], "top": "AIRMAIL", "bottom": "FLOWN ONCE", "hat": "feather", "where": "The Garden. A present from somebody with wings."},
	"deep": {"colors": [Color("ffe7b0"), Color("6a4326"), Color("fff6dd")], "top": "MINED BY HAND", "bottom": "WITH A TEASPOON", "hat": "miner", "where": "Soil. Somebody has buried it, and it is much too early."},
	"worm": {"colors": [Color("f7dcd2"), Color("a34f4a"), Color("fff4ee")], "top": "COMPOSTABLE", "bottom": "100 %", "hat": "worm", "where": "Soil. Everybody digs down. Hardly anybody digs up."},
	"tree": {"colors": [Color("e4f2cc"), Color("33702f"), Color("fbffe9")], "top": "GROWN UP", "bottom": "JUST ADD TIME", "hat": "tree", "where": "Finish the game. It takes a little longer than that."},
	"over": {"colors": [Color("e8cf9a"), Color("5a3a1e"), Color("f7e3b8")], "top": "OVERRIPE", "bottom": "BEST BEFORE: NO", "hat": "halo", "where": "Finish the Fridge and the Kitchen in overripe mode."},
}


static func found() -> Array:
	var list: Array = (Save.read("progress", "stickers") as Array).duplicate()
	if not list.has("plain"):
		list.push_front("plain")
	return list


static func has(look: String) -> bool:
	return found().has(look)


## He keeps it and puts it on right away. Returns false when he had it already.
static func give(look: String, hero: HeroModel = null) -> bool:
	if has(look):
		return false
	Save.write("progress", "stickers", found() + [look])
	Save.write("progress", "sticker", look)
	Stats.add("stickers")
	if hero:
		hero.wear(look)
		hero.squash(-0.3)
	return true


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
static func paint(c: Control, name: String, look: String, size: Vector2, at := Vector2.ZERO) -> void:
	var all: Dictionary = LOOKS.get(look, LOOKS.plain)
	var l: Array = all.colors
	var k := size.x / 384.0
	c.draw_set_transform(at + size * 0.5, 0.0, Vector2(1.48, 1.0))
	c.draw_circle(Vector2.ZERO, 124.0 * k, Color(0, 0, 0, 0.25))
	c.draw_circle(Vector2.ZERO, 121.0 * k, l[0])
	c.draw_circle(Vector2.ZERO, 108.0 * k, l[1])
	c.draw_set_transform(at)
	c.draw_rect(Rect2(size.x * 0.5 - 165 * k, size.y * 0.5 - 38 * k, 330 * k, 76 * k), l[0])
	var big := Ui.bold()
	var points := 76
	while points > 20 and big.get_string_size(name, HORIZONTAL_ALIGNMENT_CENTER, -1, int(points * k)).x > 312.0 * k:
		points -= 2
	c.draw_string(big, Vector2(0, size.y * 0.5 + points * 0.34 * k), name, HORIZONTAL_ALIGNMENT_CENTER, size.x, int(points * k), l[1])
	var above := Ui.words(all.top)
	var below := Ui.words(all.bottom)
	c.draw_string(big, Vector2(0, size.y * 0.5 - 56 * k), above, HORIZONTAL_ALIGNMENT_CENTER, size.x, Ui.fit(big, above, int(25 * k), 236.0 * k), l[2])
	c.draw_string(big, Vector2(0, size.y * 0.5 + 80 * k), below, HORIZONTAL_ALIGNMENT_CENTER, size.x, Ui.fit(big, below, int(30 * k), 196.0 * k), l[2])


## The knife went right through his sticker, and through his name. This is the half that is left on
## one of the two: at the edge, where it was cut. `material` needs the picture of a whole one.
static func half(g: VoxelGrid, voxel: float, origin: Vector3, mine: bool, material: StandardMaterial3D) -> ArrayMesh:
	material.uv1_scale = Vector3(0.5, 1, 1)
	material.uv1_offset = Vector3(0.0 if mine else 0.5, 0, 0)
	return patch(g, voxel, origin, Vector2(8.6 if mine else g.nx - 9.6, 21.0), Vector2(12.0, 15.5))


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
