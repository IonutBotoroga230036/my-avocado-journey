"""Writes the first version of scenes/kitchen.tscn. After that, edit the scene in Godot;
running this again would throw your changes away."""
import math, sys
OUT = sys.argv[1] if len(sys.argv) > 1 else "../scenes/kitchen.tscn"
FLOOR, CEILING, BACK, LOOSE = 0, 1, 2, 3
SCALE = 1.6  # the whole kitchen grew by this much in version 0.2, the cat did not
T = 4.5   # table top
C = 5.4   # counter top
S = 8.98  # shelf top
props = [
    # name, model, position, yaw, options
    ("Fridge", "fridge", (-11.4, 0, -9.4), 0, dict(heavy=True, toughness=1.7, sound="metal")),
    ("FridgeDoor", "fridge_door", (-13.6, 0, -5.45), 90, dict(heavy=True, toughness=1.5, sound="metal")),
    ("CounterDrawers", "counter_drawers", (-6.3, 0, -9.2), 0, dict(heavy=True, toughness=1.25)),
    ("CounterSink", "counter_sink", (-0.9, 0, -9.2), 0, dict(heavy=True, toughness=1.25)),
    ("Oven", "counter_oven", (4.5, 0, -9.2), 0, dict(heavy=True, toughness=1.6, sound="metal")),
    ("Faucet", "faucet", (-0.9, C, -10.7), 0, dict(anchor=LOOSE, sound="metal")),
    ("Pantry", "pantry", (10.9, 0, -10.1), 0, dict(heavy=True)),
    ("WallShelf", "wall_shelf", (-1.0, 8.3, -11.1), 0, dict(anchor=BACK)),
    ("Table", "table", (0.8, 0, 1.0), 0, dict(heavy=True, toughness=1.1)),
    ("ChairA", "chair", (-1.3, 0, -2.5), 4, dict(anchor=LOOSE)),
    ("ChairB", "chair", (2.9, 0, -2.6), -8, dict(anchor=LOOSE)),
    ("ChairC", "chair", (-1.2, 0, 4.7), 172, dict(anchor=LOOSE)),
    ("ChairD", "chair", (3.4, 0, 5.2), 205, dict(anchor=LOOSE)),
    ("Lamp", "lamp", (0.8, 12, 1.0), 0, dict(anchor=CEILING, sound="metal")),
    ("Sideboard", "sideboard", (12.55, 0, -0.6), 0, dict(heavy=True)),
    ("Plant", "plant", (11.6, 0, 8.7), 0, dict(sound="plant")),
    ("Bin", "bin", (12.7, 0, -6.6), 0, dict(anchor=LOOSE, sound="metal")),
    ("BoxBig", "box_big", (-12.0, 0, 0.6), 9, dict(sound="paper")),
    ("BoxMid", "box_mid", (-11.9, 2.7, 0.7), -18, dict(anchor=LOOSE, sound="paper", loot="lime")),
    ("BoxOpen", "box_open", (-11.6, 0, 3.9), -12, dict(anchor=LOOSE, sound="paper", loot="lime")),
    ("BagA", "paper_bag", (-9.0, 0, 1.4), 20, dict(anchor=LOOSE, voxel=0.13, sound="paper", loot="lime")),
    ("BagB", "paper_bag", (8.9, 0, 9.7), -15, dict(anchor=LOOSE, voxel=0.13, sound="paper", loot="lime")),
    ("BoxCorner", "box_mid", (0.4, 0, 9.7), 25, dict(anchor=LOOSE, sound="paper")),
    ("CatBed", "cat_bed", (-10.4, 0, 8.2), 0, dict(sound="paper")),
    ("Scratcher", "scratcher", (-12.6, 0, 6.6), 0, dict(anchor=LOOSE, voxel=0.12)),
    ("CatBowl", "cat_bowl", (-6.0, 0, 10.0), 0, dict(anchor=LOOSE, voxel=0.12, sound="glass")),
    # on the table
    ("FruitBowl", "fruit_bowl", (0.8, T, 1.0), 0, dict(anchor=LOOSE, voxel=0.12, loot="lime")),
    ("VaseTable", "vase", (-2.0, T, 0.6), 0, dict(anchor=LOOSE, voxel=0.1, sound="glass")),
    ("CerealTable", "cereal", (3.4, T, 0.2), -20, dict(anchor=LOOSE, voxel=0.12, sound="paper")),
    ("MilkTable", "milk", (3.2, T, 2.0), 15, dict(anchor=LOOSE, voxel=0.12, sound="paper")),
    ("MugTable", "mug", (-1.0, T, 2.4), 40, dict(anchor=LOOSE, voxel=0.09, sound="glass")),
    ("PlatesTable", "plates", (-1.9, T, 2.1), 0, dict(anchor=LOOSE, voxel=0.09, sound="glass")),
    # on the counters
    ("Kettle", "kettle", (5.6, C, -10.1), 30, dict(anchor=LOOSE, voxel=0.11, sound="metal")),
    ("Pot", "pot", (3.2, C, -8.8), 0, dict(anchor=LOOSE, voxel=0.11, sound="metal")),
    ("JarCoffee", "jar_coffee", (-8.2, C, -10.2), 0, dict(anchor=LOOSE, voxel=0.11, sound="glass")),
    ("JarPasta", "jar_pasta", (-7.0, C, -10.3), 0, dict(anchor=LOOSE, voxel=0.12, sound="glass")),
    ("JarJam", "jar_jam", (-5.8, C, -10.2), 0, dict(anchor=LOOSE, voxel=0.10, sound="glass")),
    ("CerealCounter", "cereal", (-4.4, C, -9.9), 12, dict(anchor=LOOSE, voxel=0.12, sound="paper")),
    ("PlatesCounter", "plates", (-3.0, C, -8.7), 0, dict(anchor=LOOSE, voxel=0.10, sound="glass")),
    ("MilkCounter", "milk", (1.3, C, -8.6), 25, dict(anchor=LOOSE, voxel=0.12, sound="paper")),
    # on the shelf
    ("ShelfJarA", "jar_pickle", (-4.0, S, -10.45), 0, dict(anchor=LOOSE, voxel=0.11, sound="glass")),
    ("ShelfJarB", "jar_jam", (-2.8, S, -10.45), 0, dict(anchor=LOOSE, voxel=0.10, sound="glass")),
    ("ShelfMugA", "mug", (-1.7, S, -10.4), 0, dict(anchor=LOOSE, voxel=0.10, sound="glass")),
    ("ShelfMugB", "mug", (-0.7, S, -10.4), 0, dict(anchor=LOOSE, voxel=0.10, sound="glass")),
    ("ShelfCan", "can_green", (0.3, S, -10.4), 0, dict(anchor=LOOSE, voxel=0.11, sound="metal")),
    ("ShelfJarC", "jar_pasta", (1.5, S, -10.45), 0, dict(anchor=LOOSE, voxel=0.12, sound="glass")),
    # on the sideboard
    ("VaseSide", "vase", (12.5, 3.0, -3.2), 0, dict(anchor=LOOSE, voxel=0.12, sound="glass")),
    ("CanSide", "can_red", (12.4, 3.0, 1.0), 0, dict(anchor=LOOSE, voxel=0.12, sound="metal")),
    ("CanSide2", "can_blue", (12.7, 3.0, 2.2), 0, dict(anchor=LOOSE, voxel=0.12, sound="metal")),
    # groceries on the floor
    ("CanFloorA", "can_red", (-9.8, 0, 3.1), 0, dict(anchor=LOOSE, voxel=0.12, sound="metal")),
    ("CanFloorB", "can_blue", (-9.2, 0, -0.4), 30, dict(anchor=LOOSE, voxel=0.12, sound="metal")),
    # things to climb on and play with
    ("Stool", "stool", (-3.4, 0, -5.4), 8, dict(anchor=LOOSE)),
    ("Books", "books", (9.6, 0, -5.6), -12, dict(anchor=LOOSE, sound="paper")),
    ("BooksB", "books", (9.8, 1.5, -5.7), 14, dict(anchor=LOOSE, sound="paper")),
    ("Crate", "crate", (-7.6, 0, 9.6), 6, dict(anchor=LOOSE, loot="lime")),
    ("CrateB", "crate", (7.6, 0, 2.4), 80, dict(anchor=LOOSE)),
    ("Yarn", "yarn", (-5.6, 0, 6.2), 0, dict(anchor=LOOSE, sound="paper")),
    ("MilkFloor", "milk", (-10.2, 0, 0.2), 10, dict(anchor=LOOSE, voxel=0.13, sound="paper")),
]
SOUNDS = ["wood", "metal", "glass", "paper", "plant", "stone"]
L = ['[gd_scene load_steps=4 format=3]', '',
     '[ext_resource type="Script" path="res://scripts/level/kitchen.gd" id="1"]',
     '[ext_resource type="Script" path="res://scripts/voxel/voxel_prop.gd" id="2"]',
     '[ext_resource type="PackedScene" path="res://scenes/kitchen_light.tscn" id="3"]', '',
     '[node name="Kitchen" type="Node3D"]', 'script = ExtResource("1")', '',
     '[node name="Light" parent="." instance=ExtResource("3")]', '']
for name, model, p, yaw, o in props:
    a = math.radians(yaw); c, s = round(math.cos(a), 5), round(math.sin(a), 5)
    L += [f'[node name="{name}" type="Node3D" parent="."]',
          f'transform = Transform3D({c}, 0, {s}, 0, 1, 0, {-s}, 0, {c}, {round(p[0] * SCALE, 3)}, {round(p[1] * SCALE, 3)}, {round(p[2] * SCALE, 3)})',
          'script = ExtResource("2")', f'model = "res://assets/props/{model}.vox"']
    L.append(f'voxel_size = {round(o.get("voxel", 0.15) * SCALE, 3)}')
    if o.get("anchor", 0): L.append(f'anchor = {o["anchor"]}')
    if o.get("toughness", 1.0) != 1.0: L.append(f'toughness = {o["toughness"]}')
    if o.get("heavy"): L.append('heavy = true')
    if o.get("sound", "wood") != "wood": L.append(f'sound = "{o["sound"]}"')
    if o.get("loot"): L.append(f'loot = "{o["loot"]}"')
    L.append('')
open(OUT, "w").write("\n".join(L))
print("wrote", OUT, len(props), "props")
