"""Writes scenes/kitchen.tscn from scratch. After that, edit the scene in Godot;
running this again would throw your changes away. Everything is in game units: the room goes
from -45 to 45 (x) and -35.5 to 35.5 (z), the avocado is 1.7 tall."""
import math, sys
OUT = sys.argv[1] if len(sys.argv) > 1 else "../scenes/kitchen.tscn"
FLOOR, CEILING, BACK, LOOSE = 0, 1, 2, 3
C, T, S, B = 10.8, 9.0, 18.36, 6.0   # tops of counters, table, wall shelves, sideboard
N = -31.8                            # counters against the north wall
heavy = dict(heavy=True)
def soft(voxel, sound, **more): return dict(anchor=LOOSE, voxel=voxel, sound=sound, **more)
props = [
    # name, model, position, yaw, options
    ("Fridge", "fridge", (-36, 0, -32.4), 0, dict(heavy, toughness=1.7, sound="metal")),
    ("FridgeDoor", "fridge_door", (-40.6, 0, -24.4), 90, dict(heavy, toughness=1.5, sound="metal")),
    ("CounterDrawers", "counter_drawers", (-24.6, 0, N), 0, dict(heavy, toughness=1.25)),
    ("CounterSink", "counter_sink", (-13.7, 0, N), 0, dict(heavy, toughness=1.25)),
    ("Oven", "counter_oven", (-2.8, 0, N), 0, dict(heavy, toughness=1.6, sound="metal")),
    ("Pantry", "pantry", (12.4, 0, -33.6), 0, heavy),
    ("CounterEast", "counter_drawers", (28.0, 0, N), 0, dict(heavy, toughness=1.25)),
    ("Table", "table", (16, 0, 1), 0, dict(heavy, toughness=1.1)),
    ("Sideboard", "sideboard", (41.9, 0, -5), 0, heavy),
    ("ChairA", "chair", (10.2, 0, -9.0), 6, dict(anchor=LOOSE)),
    ("ChairB", "chair", (21.6, 0, -9.6), -14, dict(anchor=LOOSE)),
    ("ChairC", "chair", (9.4, 0, 10.6), 170, dict(anchor=LOOSE)),
    ("ChairD", "chair", (23.6, 0, 11.6), 208, dict(anchor=LOOSE)),
    ("Lamp", "lamp", (16, 28.05, 1), 0, dict(anchor=CEILING, sound="metal")),
    ("Faucet", "faucet", (-13.7, C, -34.0), 0, dict(anchor=LOOSE, sound="metal")),
    ("WallShelf", "wall_shelf", (-13.7, 17.0, -35.5), 0, dict(anchor=BACK)),
    ("WallShelfEast", "wall_shelf", (28.0, 17.0, -35.5), 0, dict(anchor=BACK)),
    ("Plant", "plant", (39.6, 0, 29.6), 0, dict(sound="plant")),
    ("Bin", "bin", (39.0, 0, -31.6), 0, dict(anchor=LOOSE, sound="metal")),
    # the cat's corner
    ("CatBed", "cat_bed", (-36.0, 0, 9.0), 0, dict(sound="paper")),
    ("Scratcher", "scratcher", (-41.2, 0, -3.0), 0, dict(anchor=LOOSE)),
    ("CatBowl", "cat_bowl", (-38.0, 0, 18.6), 0, soft(0.15, "glass")),
    ("Yarn", "yarn", (-13.4, 0, 14.0), 0, dict(anchor=LOOSE, sound="paper")),
    # on the walls
    ("Portrait", "cat_portrait", (-45, 17.4, 9.0), 90, dict(anchor=BACK)),
    ("Clock", "wall_clock", (0.6, 21.6, -35.5), 0, dict(anchor=BACK, sound="glass")),
    ("Drawing", "child_drawing", (-15.0, 15.6, 35.5), 180, dict(anchor=BACK, sound="paper")),
    # groceries, still not put away
    ("BoxBig", "box_big", (-38.6, 0, 29.4), 9, dict(sound="paper")),
    ("BoxMid", "box_mid", (-38.4, 5.4, 29.6), -18, dict(anchor=LOOSE, sound="paper", loot="lime")),
    ("BoxOpen", "box_open", (-29.6, 0, 30.6), -12, dict(anchor=LOOSE, sound="paper", loot="lime")),
    ("BagA", "paper_bag", (-34.0, 0, 24.6), 20, soft(0.13, "paper", loot="lime")),
    ("BagB", "paper_bag", (31.0, 0, 31.4), -15, soft(0.13, "paper", loot="lime")),
    ("BoxCorner", "box_mid", (2.0, 0, 31.8), 25, dict(anchor=LOOSE, sound="paper", loot="lime")),
    ("CanFloorA", "can_red", (-31.0, 0, 23.0), 0, soft(0.12, "metal")),
    ("CanFloorB", "can_blue", (-25.6, 0, 28.6), 30, soft(0.12, "metal")),
    ("MilkFloor", "milk", (-29.0, 0, 26.0), 10, soft(0.14, "paper")),
    # things to climb on
    ("Stool", "stool", (-19.4, 0, -25.6), 8, dict(anchor=LOOSE)),
    ("StoolEast", "stool", (19.6, 0, -27.6), -20, dict(anchor=LOOSE)),
    ("Books", "books", (5.0, 0, -28.4), -12, dict(anchor=LOOSE, sound="paper")),
    ("BooksB", "books", (5.2, 3.0, -28.5), 14, dict(anchor=LOOSE, sound="paper")),
    ("Crate", "crate", (-14.6, 0, -21.6), 78, dict(anchor=LOOSE, voxel=0.14, loot="lime")),
    ("CrateB", "crate", (36.0, 0, 13.4), 80, dict(anchor=LOOSE, voxel=0.14)),
    ("CrateC", "crate", (-11.0, 0, 31.6), 4, dict(anchor=LOOSE, voxel=0.14, loot="lime")),
    # on the table
    ("FruitBowl", "fruit_bowl", (16.0, T, 1.0), 0, soft(0.14, "wood", loot="lime")),
    ("VaseTable", "vase", (10.8, T, 0.2), 0, soft(0.11, "glass")),
    ("CerealTable", "cereal", (21.4, T, -0.8), -20, soft(0.13, "paper")),
    ("MilkTable", "milk", (21.0, T, 3.0), 15, soft(0.13, "paper")),
    ("MugTable", "mug", (12.6, T, 3.8), 40, soft(0.10, "glass")),
    ("PlatesTable", "plates", (17.6, T, 4.0), 0, soft(0.10, "glass")),
    # on the counters
    ("JarCoffee", "jar_coffee", (-28.4, C, -33.8), 0, soft(0.12, "glass")),
    ("JarPasta", "jar_pasta", (-25.8, C, -34.0), 0, soft(0.13, "glass")),
    ("JarJam", "jar_jam", (-23.4, C, -33.8), 0, soft(0.11, "glass")),
    ("CerealCounter", "cereal", (-20.6, C, -33.6), 12, soft(0.13, "paper")),
    ("PlatesCounter", "plates", (-17.4, C, -31.0), 0, soft(0.11, "glass")),
    ("MilkCounter", "milk", (-9.6, C, -31.4), 25, soft(0.13, "paper")),
    ("Kettle", "kettle", (-0.4, C, -33.6), 30, soft(0.12, "metal")),
    ("Pot", "pot", (-5.4, C, -31.4), 0, soft(0.12, "metal")),
    ("JarEast", "jar_pickle", (31.0, C, -33.6), 0, soft(0.12, "glass")),
    ("CanEast", "can_green", (25.4, C, -33.2), 0, soft(0.12, "metal")),
    ("MugEast", "mug", (28.4, C, -32.4), 60, soft(0.10, "glass")),
    # on the wall shelves
    ("ShelfJarA", "jar_pickle", (-19.6, S, -34.1), 0, soft(0.12, "glass")), ("ShelfJarB", "jar_jam", (-16.8, S, -34.1), 0, soft(0.11, "glass")),
    ("ShelfMugA", "mug", (-14.4, S, -34.0), 0, soft(0.11, "glass")), ("ShelfMugB", "mug", (-12.2, S, -34.0), 0, soft(0.11, "glass")),
    ("ShelfCan", "can_green", (-10.0, S, -34.0), 0, soft(0.12, "metal")), ("ShelfJarC", "jar_pasta", (-7.8, S, -34.1), 0, soft(0.13, "glass")),
    ("ShelfJarD", "jar_coffee", (23.0, S, -34.1), 0, soft(0.12, "glass")), ("ShelfVase", "vase", (27.4, S, -34.0), 0, soft(0.10, "glass")), ("ShelfCanB", "can_blue", (32.0, S, -34.0), 0, soft(0.12, "metal")),
    # on the sideboard
    ("VaseSide", "vase", (41.8, B, -10.2), 0, soft(0.13, "glass")), ("CanSide", "can_red", (41.6, B, -1.6), 0, soft(0.12, "metal")), ("CanSide2", "can_blue", (42.0, B, 0.6), 0, soft(0.12, "metal")),
]
L = ['[gd_scene load_steps=4 format=3]', '',
     '[ext_resource type="Script" path="res://scripts/level/kitchen.gd" id="1"]',
     '[ext_resource type="Script" path="res://scripts/voxel/voxel_prop.gd" id="2"]',
     '[ext_resource type="PackedScene" path="res://scenes/kitchen_light.tscn" id="3"]', '',
     '[node name="Kitchen" type="Node3D"]', 'script = ExtResource("1")', '',
     '[node name="Light" parent="." instance=ExtResource("3")]', '']
for name, model, p, yaw, o in props:
    a = math.radians(yaw); c, s = round(math.cos(a), 5), round(math.sin(a), 5)
    L += [f'[node name="{name}" type="Node3D" parent="."]',
          f'transform = Transform3D({c}, 0, {s}, 0, 1, 0, {-s}, 0, {c}, {p[0]}, {p[1]}, {p[2]})',
          'script = ExtResource("2")', f'model = "res://assets/props/fine/{model}.vox"', f'voxel_size = {o.get("voxel", 0.15)}']
    if o.get("anchor", 0): L.append(f'anchor = {o["anchor"]}')
    if o.get("toughness", 1.0) != 1.0: L.append(f'toughness = {o["toughness"]}')
    if o.get("heavy"): L.append('heavy = true')
    if o.get("sound", "wood") != "wood": L.append(f'sound = "{o["sound"]}"')
    if o.get("loot"): L.append(f'loot = "{o["loot"]}"')
    L.append('')
open(OUT, "w").write("\n".join(L))
print("wrote", OUT, len(props), "props")
