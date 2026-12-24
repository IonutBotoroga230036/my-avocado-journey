"""Writes scenes/kitchen.tscn from scratch. After that, edit the scene in Godot;
running this again would throw your changes away. Everything is in game units: the room goes
from -39 to 39 (x) and -31.5 to 31.5 (z), the avocado is 1.7 tall."""
import math, sys
OUT = sys.argv[1] if len(sys.argv) > 1 else "../scenes/kitchen.tscn"
FLOOR, CEILING, BACK, LOOSE = 0, 1, 2, 3
C, T, S, B, W = 10.8, 9.0, 18.36, 6.0, 12.6   # tops of counters, table, wall shelves, sideboard, window sill
N = -27.8                                     # counters against the north wall
NORTH, SOUTH, WEST, EAST = 0, 180, 90, -90    # which way something on that wall has to look
heavy = dict(heavy=True)
def soft(voxel, sound, **more): return dict(anchor=LOOSE, voxel=voxel, sound=sound, **more)
def wall(sound="wood", **more): return dict(anchor=BACK, sound=sound, **more)
props = [
    # name, model, position, yaw, options
    # ------------------------------------------------ north wall: fridge, counters, stove, pantry
    ("Fridge", "fridge", (-32, 0, -28.4), 0, dict(heavy, toughness=1.7, sound="metal")),
    ("FridgeDoor", "fridge_door", (-36.6, 0, -20.4), 90, dict(heavy, toughness=1.5, sound="metal")),
    ("Tray", "tray", (-31.6, 17.7, -26.0), 0, dict(toughness=1.6, sound="metal")),
    ("FridgeNotes", "fridge_notes", (-27.65, 15.4, -27.4), 90, wall("paper", voxel=0.12)),
    ("CounterDrawers", "counter_drawers", (-20.6, 0, N), 0, dict(heavy, toughness=1.25)),
    ("CounterSink", "counter_sink", (-9.7, 0, N), 0, dict(heavy, toughness=1.25)),
    ("Oven", "counter_oven", (1.2, 0, N), 0, dict(heavy, toughness=1.6, sound="metal")),
    ("Books", "books", (8.9, 0, -28.2), 84, dict(anchor=LOOSE, sound="paper")),
    ("BooksB", "books", (9.0, 3.0, -28.3), 96, dict(anchor=LOOSE, sound="paper")),
    ("Pantry", "pantry", (17.2, 0, -29.6), 0, heavy),
    ("CounterEast", "counter_drawers", (28.6, 0, N), 0, dict(heavy, toughness=1.25)),
    ("Bin", "bin", (36.5, 0, -28.8), 0, dict(anchor=LOOSE, sound="metal")),
    ("UpperCabinet", "upper_cabinet", (-20.6, 20.6, -31.5), NORTH, wall()),
    ("SpiceRack", "spice_rack", (-5.9, 13.3, -31.5), NORTH, wall("glass", voxel=0.11)),
    ("WallShelf", "shelf_short", (-9.7, 17.0, -31.5), NORTH, wall()),
    ("Hood", "hood", (1.2, 22.5, -31.5), NORTH, wall("metal")),
    ("Clock", "wall_clock", (10.0, 21.7, -31.5), NORTH, wall("glass")),
    ("WallPlates", "wall_plates", (19.0, 24.2, -31.5), NORTH, wall("glass")),
    ("WallShelfEast", "shelf_short", (29.2, 17.0, -31.5), NORTH, wall()),
    ("Utensils", "utensils", (29.2, 13.25, -31.5), NORTH, wall("metal", voxel=0.10)),
    ("Garlic", "garlic", (37.5, 18.4, -31.5), NORTH, wall("paper", voxel=0.13)),
    ("Faucet", "faucet", (-9.7, C, -30.0), 0, dict(anchor=LOOSE, sound="metal")),
    # ------------------------------------------------ west wall: this side belongs to the cat
    ("CatBed", "cat_bed", (-32.0, 0, 8.0), 0, dict(sound="paper", surface="soft")),
    ("CatTree", "cat_tree", (-34.6, 0, -7.4), WEST, dict(heavy)),
    ("CatBowl", "cat_bowl", (-36.2, 0, 15.0), 0, soft(0.15, "glass")),
    ("CatWater", "cat_bowl", (-31.4, 0, 16.6), 40, soft(0.13, "glass")),
    ("FoodBag", "food_bag", (-36.8, 0, -14.4), 84, soft(0.14, "paper")),
    ("HallDoor", "room/door_hall", (-39.7, 11.85, 24.4), WEST, wall(toughness=60.0)),  # to the living room and the rest of the house
    ("HallDoorFrame", "room/door_frame", (-39.0, 12.6, 24.4), WEST, wall(toughness=60.0)),
    ("Portrait", "cat_portrait", (-39, 17.4, 8.0), WEST, wall()),
    ("NightLight", "night_light", (-39, 5.2, 0.6), WEST, wall("glass", voxel=0.12)),
    ("PhotoFamily", "photo_family", (-39, 21.6, -10.8), WEST, wall()),
    ("PhotoCat", "photo_cat", (-39, 21.0, -3.6), WEST, wall()),
    # ------------------------------------------------ south wall: groceries, toys, the way out
    ("BoxBig", "box_big", (-26.8, 0, 27.4), 9, dict(sound="paper")),
    ("BoxMid", "box_mid", (-26.6, 5.4, 27.6), -18, dict(anchor=LOOSE, sound="paper", loot="lime")),
    ("BoxOpen", "box_open", (-19.4, 0, 27.6), -12, dict(anchor=LOOSE, sound="paper", loot="lime")),
    ("BagA", "paper_bag", (-22.8, 0, 21.8), 20, soft(0.13, "paper", loot="lime")),
    ("CanFloorA", "can_red", (-26.6, 0, 21.4), 0, soft(0.12, "metal")),
    ("CanFloorB", "can_blue", (-15.6, 0, 25.0), 30, soft(0.12, "metal")),
    ("PrintAvocado", "print_avocado", (-27.0, 18.6, 31.5), SOUTH, wall()),
    ("Drawing", "child_drawing", (-14.6, 16.4, 31.5), SOUTH, wall("paper")),
    ("DrawingCat", "drawing_cat", (-5.6, 14.6, 31.5), SOUTH, wall("paper")),
    ("BlockA", "block_a", (-7.6, 0, 27.6), 184, soft(0.15, "wood")), ("BlockV", "block_v", (-10.0, 0, 27.8), 176, soft(0.15, "wood")),
    ("BlockO", "block_o", (-12.4, 0, 27.5), 182, soft(0.15, "wood")), ("BlockC", "block_c", (-11.2, 2.1, 27.7), 187, soft(0.15, "wood")),
    ("BlockD", "block_d", (-4.6, 0, 26.0), 140, soft(0.15, "wood")), ("ToyCar", "toy_car", (-13.4, 0, 22.6), 24, soft(0.13, "wood")),
    ("BoxCorner", "box_mid", (0.4, 0, 27.6), 25, dict(anchor=LOOSE, sound="paper", loot="lime")),
    ("Broom", "broom", (3.0, 9.15, 31.5), SOUTH, wall()),
    ("BackDoor", "back_door", (12.6, 12.45, 31.5), SOUTH, wall()),
    ("MomList", "room/mom_list", (24.0, 9.0, 31.5), SOUTH, wall("paper", voxel=0.10)),
    ("Doormat", "doormat", (12.6, 0, 27.6), 0, dict(sound="paper", surface="soft")),
    ("Boots", "boots", (22.4, 0, 28.2), 200, soft(0.14, "paper")),
    ("CoatRack", "coat_rack", (28.6, 15.4, 31.5), SOUTH, wall("paper")),
    ("Plant", "plant", (34.0, 0, 23.4), 0, dict(sound="plant")),
    ("HangingPlant", "flower_pot_hanging", (-34.4, 28.05, 27.0), 0, dict(anchor=CEILING, sound="plant")),
    # ------------------------------------------------ east wall: the window
    ("Sideboard", "sideboard", (35.9, 0, -6.0), 0, heavy),
    ("Radiator", "radiator", (38.1, 0, 10.0), EAST, dict(toughness=1.5, sound="metal")),
    ("Sill", "sill", (39, 12.3, 1.95), EAST, wall(toughness=1.3)),
    ("CurtainRod", "curtain_rod", (39, 25.3, 1.95), EAST, wall()),
    ("Calendar", "calendar", (39, 16.4, -20.8), EAST, wall("paper")),
    ("KeyRack", "key_rack", (39, 20.4, 28.2), EAST, wall("metal")),
    ("CorkBoard", "cork_board", (39, 15.6, 24.2), EAST, wall("paper")),
    ("HerbA", "herb_a", (37.5, W, 6.0), 20, soft(0.12, "plant")), ("HerbB", "herb_b", (37.5, W, 9.6), 90, soft(0.12, "plant")), ("HerbC", "herb_c", (37.5, W, 13.2), 0, soft(0.12, "plant")),
    ("BooksC", "books", (35.4, 0, -15.8), 6, dict(anchor=LOOSE, sound="paper")),
    ("StepLadder", "step_ladder", (28.2, 0, -20.4), 0, dict(toughness=1.2)),
    # ------------------------------------------------ in the middle
    ("Table", "table", (14.5, 0, 0), 0, dict(heavy, toughness=1.1)),
    ("ChairA", "chair", (8.7, 0, -9.8), 6, dict(anchor=LOOSE)),
    ("ChairB", "chair", (20.1, 0, -10.4), -14, dict(anchor=LOOSE)),
    ("ChairC", "chair", (8.4, 0, 10.4), 170, dict(anchor=LOOSE)),
    ("ChairD", "chair", (22.1, 0, 10.6), 208, dict(anchor=LOOSE)),
    ("Lamp", "lamp", (14.5, 28.05, 0), 0, dict(anchor=CEILING, sound="metal")),
    ("Stool", "stool", (-14.4, 0, -21.2), 8, dict(anchor=LOOSE)),
    ("Crate", "crate", (-8.4, 0, -20.2), 78, dict(anchor=LOOSE, voxel=0.14, loot="lime")),
    ("Laundry", "laundry_basket", (-22.6, 0, -19.4), 4, dict(sound="paper", surface="soft")),
    ("Yarn", "yarn", (-15.8, 0, 13.4), 0, dict(anchor=LOOSE, sound="paper")),
    ("Slippers", "slippers", (-19.6, 0, -4.8), 60, soft(0.13, "paper", surface="soft")),
    ("ToyMouse", "toy_mouse", (-1.6, 0, 14.4), 40, soft(0.10, "paper", surface="squeak")),
    ("CrispBag", "crisp_bag", (4.6, 0, 15.8), 30, soft(0.13, "paper")),
    ("CrispsA", "crisps", (3.6, 0, 3.2), 0, dict(sound="paper", surface="crisps")),
    ("CrispsB", "crisps", (3.4, 0, 10.6), 70, dict(sound="paper", surface="crisps", voxel=0.17)),
    ("CrispsC", "crisps", (-3.0, 0, 18.8), 140, dict(sound="paper", surface="crisps")),
    # ------------------------------------------------ on the table
    ("FruitBowl", "fruit_bowl", (14.5, T, 0.6), 0, soft(0.14, "wood", loot="lime")),
    ("VaseTable", "vase", (9.4, T, -0.8), 0, soft(0.11, "glass")),
    ("CerealTable", "cereal", (19.6, T, -2.0), -20, soft(0.13, "paper")),
    ("MilkTable", "milk", (20.2, T, 1.8), 15, soft(0.13, "paper")),
    ("MugTable", "mug", (11.2, T, 3.0), 40, soft(0.10, "glass")),
    ("PlatesTable", "plates", (17.0, T, 3.0), 0, soft(0.10, "glass")),
    ("CakeDome", "cake_dome", (12.0, T, -2.8), 0, soft(0.10, "glass")),
    ("GuacBowl", "film/bowl_empty", (16.1, T, -3.5), 90, soft(0.072, "glass")),  # it was full yesterday, and there was a spoon in it. See opening_film.gd
    # ------------------------------------------------ on the counters
    ("Towel", "towel", (-23.6, C, -25.7), 6, soft(0.10, "paper", surface="soft")),
    ("Microwave", "microwave", (-22.9, C, -29.5), 0, soft(0.11, "metal")),
    ("Toaster", "toaster", (-17.6, C, -29.0), -4, soft(0.11, "metal")),
    ("KnifeBlock", "knife_block", (33.0, C, -25.3), 0, soft(0.11, "wood")),
    ("Soap", "soap", (-13.6, C, -30.5), 20, soft(0.10, "paper")), ("Sponge", "sponge", (-13.8, C, -28.0), 80, soft(0.10, "paper", surface="soft")),
    ("GlassA", "glass", (-12.2, C, -24.8), 0, soft(0.075, "glass")), ("GlassB", "glass", (-9.6, C, -24.9), 0, soft(0.075, "glass")), ("GlassC", "glass", (-7.0, C, -24.7), 0, soft(0.075, "glass")),
    ("Cookbook", "cookbook", (8.9, T, 2.8), 30, soft(0.095, "paper")),
    ("Pot", "pot", (-0.8, C, -29.4), 0, soft(0.10, "metal")),
    ("Kettle", "kettle", (3.6, C, -29.5), 30, soft(0.11, "metal")),
    ("OvenMitt", "oven_mitt", (5.2, C, -25.8), 80, soft(0.10, "paper", surface="soft")),
    ("PaperRoll", "paper_roll", (25.2, C, -30.0), 0, soft(0.11, "paper")),
    ("BreadBox", "bread_box", (30.4, C, -28.7), 0, soft(0.12, "wood")),
    ("Scale", "scale", (24.9, C, -26.4), 30, soft(0.12, "metal")),
    ("Crock", "crock", (28.6, C, -26.0), 0, soft(0.10, "glass")),
    ("MugEast", "mug", (30.6, C, -25.6), 60, soft(0.10, "glass")),
    # ------------------------------------------------ on the wall shelves
    ("ShelfJarA", "jar_pickle", (-13.8, S, -30.1), 0, soft(0.12, "glass")), ("ShelfJarB", "jar_jam", (-11.4, S, -30.1), 0, soft(0.11, "glass")),
    ("ShelfMugA", "mug", (-9.4, S, -30.0), 0, soft(0.11, "glass")), ("ShelfCan", "can_green", (-7.4, S, -30.0), 0, soft(0.12, "metal")), ("ShelfJarC", "jar_pasta", (-5.3, S, -30.1), 0, soft(0.12, "glass")),
    ("Radio", "radio", (26.6, S, -30.3), 0, soft(0.11, "wood")), ("ShelfVase", "vase", (30.8, S, -30.0), 0, soft(0.09, "glass")), ("EggTimer", "egg_timer", (33.3, S, -30.1), 0, soft(0.10, "metal")),
    # ------------------------------------------------ on the sideboard, a staircase for small people
    ("BooksSide", "books", (35.7, B, -9.4), 91, dict(anchor=LOOSE, sound="paper")),
    ("VaseSide", "vase", (36.4, B, -3.4), 0, soft(0.12, "glass")), ("CanSide", "can_red", (36.0, B, -0.2), 0, soft(0.12, "metal")), ("BoardWood", "board_wood", (38.4, B, -4.9), -90, soft(0.10, "wood")),
    ("PotSide", "herb_a", (34.2, B, -5.4), 50, soft(0.11, "plant")),
]
if __name__ == "__main__":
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
              'script = ExtResource("2")', f'model = "res://assets/props/{model if "/" in model else "fine/" + model}.vox"', f'voxel_size = {o.get("voxel", 0.15)}']
        if o.get("anchor", 0): L.append(f'anchor = {o["anchor"]}')
        if o.get("toughness", 1.0) != 1.0: L.append(f'toughness = {o["toughness"]}')
        if o.get("heavy"): L.append('heavy = true')
        if o.get("sound", "wood") != "wood": L.append(f'sound = "{o["sound"]}"')
        if o.get("loot"): L.append(f'loot = "{o["loot"]}"')
        if o.get("surface"): L.append(f'surface = "{o["surface"]}"')
        L.append('')
    open(OUT, "w").write("\n".join(L))
    print("wrote", OUT, len(props), "props")
