"""Writes the first version of scenes/fridge.tscn. After that, edit the scene in Godot;
running this again would throw your changes away. How high every shelf is: see FLOORS in fridge.gd."""
import math, sys
OUT = sys.argv[1] if len(sys.argv) > 1 else "../scenes/fridge.tscn"
FLOOR, CEILING, BACK, LOOSE = 0, 1, 2, 3
Y = [0.0, 10.0, 20.0, 30.0, 40.0, 50.0, 60.0, 75.0]
S = 10.0
props = [
    # 0: vegetables. Left to right: the start, two dividers, the stairs on the right.
    ("CucumberA", "cucumber", (-11.0, 0, -5.4), 4, dict(sound="plant")), ("CarrotA", "carrot", (-8.0, 0, 5.2), -14, dict(sound="plant", anchor=LOOSE)), ("CarrotB", "carrot", (-13.4, 0, 5.6), 20, dict(sound="plant", anchor=LOOSE)),
    ("BroccoliA", "broccoli", (-15.6, 0, 0.6), 0, dict(sound="plant")), ("TomatoA", "tomato", (-2.6, 0, 4.4), 0, dict(sound="plant", anchor=LOOSE)), ("TomatoB", "tomato", (-1.4, 0, -4.6), 40, dict(sound="plant", anchor=LOOSE)),
    ("TomatoC", "tomato", (-3.4, 0, -5.3), 70, dict(sound="plant", anchor=LOOSE)), ("MushroomA", "mushroom", (-7.2, 0, -3.6), 0, dict(sound="plant", anchor=LOOSE)), ("MushroomB", "mushroom", (-6.4, 0, -5.6), 50, dict(sound="plant", anchor=LOOSE, voxel=0.16)),
    ("BroccoliB", "broccoli", (4.4, 0, -4.4), 30, dict(sound="plant")), ("GrapesA", "grapes", (4.6, 0, 4.8), 10, dict(sound="plant")),
    ("StairPunnet", "punnet", (9.2, 0, 2.6), 0, dict(sound="paper", loot="lime", heavy=True)), ("StairCabbage", "cabbage", (13.0, 0, -2.6), 0, dict(sound="plant", heavy=True, toughness=1.5)), ("StairJuice", "juice", (15.8, 0, 3.4), 0, dict(sound="paper", heavy=True, toughness=1.6)),
    ("BroccoliC", "broccoli", (8.0, 0, -5.0), 0, dict(sound="plant")), ("CucumberB", "cucumber", (11.0, 0, 6.0), 0, dict(sound="plant")),
    ("PepperRed", "fridge/pepper_red", (-16.4, 0, -4.9), 20, dict(sound="plant", voxel=0.17)), ("PepperYellow", "fridge/pepper_yellow", (-16.6, 0, 5.5), 0, dict(sound="plant", voxel=0.17)), ("Eggplant", "fridge/eggplant", (-0.4, 0, 5.8), 8, dict(sound="plant", voxel=0.17)),
    ("Corn", "fridge/corn", (-10.4, 0, 6.1), -4, dict(sound="plant", voxel=0.16)), ("Onion", "fridge/onion", (0.2, 0, -6.2), 0, dict(sound="plant", voxel=0.12)), ("Leek", "fridge/leek", (15.4, 0, -6.2), 0, dict(sound="plant", voxel=0.15)), ("Lettuce", "fridge/lettuce", (16.2, 0, -0.6), 0, dict(sound="plant", voxel=0.13)),
    # 1: eggs and milk. Right to left: a gap to dash over, an island, a gap full of eggs, milk stairs.
    ("CreamA", "cream_box", (8.4, S, -5.4), 0, dict(sound="paper")), ("YogurtA", "yogurt", (10.8, S, -5.2), 0, dict(sound="paper", anchor=LOOSE)), ("YogurtB", "yogurt", (11.2, S, 5.4), 0, dict(sound="paper", anchor=LOOSE, loot="lime")),
    ("MilkIsland", "fridge/milk_missing", (-2.8, S, -5.0), 52, dict(sound="paper", voxel=0.1)), ("YogurtC", "yogurt", (-1.6, S, 5.4), 0, dict(sound="paper", anchor=LOOSE)),
    *[(f"Egg{i}", "egg", (x, S - 1.96, z), 0, dict(sound="glass", surface="egg")) for i, (x, z) in enumerate(((-6.4, -1.6), (-8.3, -1.6), (-10.2, -1.6), (-6.6, 1.6), (-8.5, 1.6), (-10.4, 1.6), (-11.9, 0.0)))],
    ("StairCream", "cream_box", (-13.9, S, 3.2), 90, dict(sound="paper", heavy=True, toughness=1.6)), ("StairMilkBox", "tupper", (-16.2, S, -1.6), 90, dict(sound="paper", heavy=True, toughness=1.8)), ("StairMilkBox2", "tupper", (-16.2, S + 2.4, -1.6), 90, dict(sound="paper", heavy=True, toughness=1.8)),
    ("StairMilk", "milk_big", (-14.4, S, -5.2), 0, dict(sound="paper", heavy=True, toughness=1.8)), ("MilkBack", "milk_big", (-17.0, S, 5.2), 0, dict(sound="paper")),
    ("EggCarton", "fridge/egg_carton", (8.3, S, 5.6), 0, dict(sound="paper", voxel=0.15)), ("CreamCan", "fridge/cream_can", (6.7, S, -6.0), 0, dict(sound="metal", voxel=0.17)), ("BakingSoda", "fridge/baking_soda", (-4.6, S, -6.3), 0, dict(sound="paper", voxel=0.11)),
    # 2: leftovers. Left to right: a wall to shoot through, the cheese drawer that is too high with the seed, stairs.
    ("KetchupA", "ketchup", (-11.0, 2 * S, -5.4), 0, dict(sound="paper")), ("MustardA", "mustard", (-8.8, 2 * S, -5.6), 20, dict(sound="paper")), ("PizzaA", "pizza", (-9.5, 2 * S, 4.0), 0, dict(sound="paper", loot="lime", voxel=0.135)),
    ("NoteDad", "fridge/note_dad", (-9.5, 2 * S + 0.80, 4.0), (-90, -90, 0), dict(sound="paper", voxel=0.085, anchor=BACK)),
    ("Wall", "leftovers", (-5.6, 2 * S, 0.0), 0, dict(sound="paper", toughness=0.75)),
    # (Nothing to climb on between the wall and the drawer: this is where he learns to leave the seed.)
    ("Sushi", "fridge/sushi", (-1.4, 2 * S, 5.6), 0, dict(sound="paper", voxel=0.12)),
    ("JamB", "jam_big", (4.6, 2 * S + 6.0, -5.2), 0, dict(sound="glass", loot="lime")), ("KetchupB", "ketchup", (7.0, 2 * S + 6.0, -5.6), 0, dict(sound="paper")), ("Olives", "fridge/olives", (8.4, 2 * S + 6.0, 5.2), 0, dict(sound="glass", voxel=0.13)),
    ("StairTupper", "tupper", (13.6, 2 * S, 2.4), 90, dict(sound="paper", heavy=True, toughness=1.8)), ("StairTupperB", "tupper", (13.6, 2 * S + 2.4, 2.4), 90, dict(sound="paper", heavy=True, toughness=1.8)), ("StairTupperC", "tupper", (13.6, 2 * S + 4.8, 2.4), 90, dict(sound="paper", heavy=True, toughness=1.8)),
    ("JamC", "jam_big", (15.4, 2 * S + 0.9, -4.6), 0, dict(sound="glass")), ("PizzaB", "pizza", (14.6, 2 * S, -3.4), 0, dict(sound="paper", voxel=0.15)), ("Noodles", "fridge/noodle_box", (16.4, 2 * S, 5.4), -20, dict(sound="paper", voxel=0.14)), ("TinOpen", "fridge/tin_open", (11.6, 2 * S, -5.6), 0, dict(sound="metal", voxel=0.13)),
    # 3: dessert. Right to left: slippery butter, bouncing jelly.
    ("ButterA", "butter_slide", (3.9, 3 * S - 1.5, -0.6), (4, 0, 13), dict(sound="paper", surface="butter", toughness=1.6)), ("ButterB", "butter_pat", (-4.0, 3 * S - 2.2, 1.0), (12, 0, 0), dict(sound="paper", surface="butter", toughness=1.6)),
    # Both lie on a wire rack, see _fittings() in fridge.gd. The small one is propped up on sugar, that is why it is so steep.
    ("SugarA", "fridge/sugar_cube", (-5.3, 3 * S - 2.71, -0.75), 12, dict(sound="stone", voxel=0.11)), ("SugarB", "fridge/sugar_cube", (-2.8, 3 * S - 2.71, -0.8), -20, dict(sound="stone", voxel=0.11)),
    ("YogurtD", "yogurt", (10.0, 3 * S, -5.6), 0, dict(sound="paper", anchor=LOOSE)), ("JellyA", "jelly_yellow", (-10.0, 3 * S, 1.6), 0, dict(sound="plant", surface="jelly", toughness=2.0)), ("JellyB", "jelly_red", (-15.3, 3 * S, -1.4), 0, dict(sound="plant", surface="jelly", toughness=2.5)),
    ("Cake", "cake", (-10.6, 3 * S, -4.2), 200, dict(sound="paper", loot="lime", voxel=0.15)), ("JellyC", "jelly_green", (-16.2, 3 * S, 5.0), 0, dict(sound="plant", surface="jelly", toughness=2.5, voxel=0.13)),
    ("PuddingA", "fridge/pudding_choc", (11.2, 3 * S, 5.6), 0, dict(sound="paper", voxel=0.13)), ("PuddingB", "fridge/pudding_vanilla", (9.4, 3 * S, 5.9), 0, dict(sound="paper", voxel=0.11)), ("DonutA", "fridge/donut_pink", (-13.0, 3 * S, 5.7), 0, dict(sound="paper", voxel=0.12)), ("DonutB", "fridge/donut_choc", (-7.9, 3 * S, 5.7), 0, dict(sound="paper", voxel=0.11)),
    ("Macarons", "fridge/macarons", (12.0, 3 * S, -5.9), 0, dict(sound="paper", voxel=0.12)), ("Bunny", "fridge/choc_bunny", (-17.0, 3 * S, -5.4), 25, dict(sound="plant", voxel=0.11)), ("BerryA", "fridge/strawberry", (-7.2, 3 * S, -5.8), 0, dict(sound="plant", anchor=LOOSE, voxel=0.13)), ("BerryB", "fridge/strawberry", (-7.6, 3 * S, -4.4), 60, dict(sound="plant", anchor=LOOSE, voxel=0.12)),
    # 4: dinner. The parts of the bow are hidden here, see fridge_chapter.gd.
    ("Platter", "platter", (0.6, 4 * S, -1.4), 0, dict(sound="glass", heavy=True, toughness=2.0)), ("Chicken", "chicken", (0.6, 4 * S + 0.6, -1.4), 0, dict(sound="plant", toughness=1.1)),
    ("Asparagus", "asparagus", (-8.6, 4 * S, -4.6), 8, dict(sound="plant")), ("CheeseCubes", "cheese_cubes", (6.4, 4 * S, 4.9), 0, dict(sound="plant", toughness=1.4)),
    ("GrapesB", "grapes", (-6.6, 4 * S, 5.0), 160, dict(sound="plant")), ("TomatoD", "tomato", (-3.6, 4 * S, 5.4), 0, dict(sound="plant", anchor=LOOSE)), ("MustardB", "mustard", (10.6, 4 * S, -5.6), -10, dict(sound="paper")), ("JamD", "jam_big", (13.4, 4 * S, -5.2), 0, dict(sound="glass", loot="lime", anchor=LOOSE)),
    ("BroccoliD", "broccoli", (-10.6, 4 * S, 5.2), 0, dict(sound="plant")),
    ("Salad", "fridge/salad_bowl", (12.4, 4 * S, 4.7), 0, dict(sound="glass", voxel=0.12)), ("Gravy", "fridge/gravy_boat", (-2.6, 4 * S, -5.8), 8, dict(sound="glass", voxel=0.12)), ("Sausages", "fridge/sausages", (6.6, 4 * S, -5.4), 0, dict(sound="plant", voxel=0.13)),
    ("CheeseUp", "fridge/cheese_slice", (11.82, 5 * S - 1.68, 0.0), 0, dict(sound="plant", voxel=0.1)),
    # 5: salami, then a drawbridge made of chocolate. Behind it the biscuit tin (see fridge.gd).
    ("Salami", "salami", (1.9, 6 * S - 1.5, -1.6), 0, dict(sound="plant", anchor=CEILING, toughness=1.6, voxel=0.128)), ("SalamiB", "salami", (-0.8, 6 * S - 1.5, -4.6), 0, dict(sound="plant", anchor=CEILING, voxel=0.12)), ("SalamiC", "salami", (4.2, 6 * S - 1.5, 4.2), 0, dict(sound="plant", anchor=CEILING, voxel=0.125)),
    ("Ham", "fridge/ham", (4.6, 6 * S - 1.5, -4.6), 30, dict(sound="plant", anchor=CEILING, voxel=0.14)), ("HamB", "fridge/ham", (-1.6, 6 * S - 1.5, 4.2), 10, dict(sound="plant", anchor=CEILING, voxel=0.12)),
    ("CheeseAcross", "fridge/cheese_slice", (-3.78, 5 * S - 1.68, 0.0), 0, dict(sound="plant", voxel=0.1)), ("CheeseWheel", "fridge/cheese_wheel", (10.4, 5 * S, -5.0), 20, dict(sound="plant", voxel=0.15)), ("SodaRed", "can_red", (11.6, 5 * S, 5.9), 0, dict(sound="metal", voxel=0.15)),
    ("SpoolRed", "fridge/spool_red", (-16.2, 5 * S, 0.2), 0, dict(sound="wood", heavy=True, toughness=2.0, voxel=0.15)), ("SpoolGreen", "fridge/spool_green", (-16.2, 5 * S + 2.4, 0.2), 0, dict(sound="wood", heavy=True, toughness=2.0, voxel=0.14)),
    ("SpoolBlue", "fridge/spool_blue", (-15.4, 5 * S, -4.4), 0, dict(sound="wood", heavy=True, toughness=2.0, voxel=0.24)), ("SpoolBlueB", "fridge/spool_blue", (-15.4, 5 * S + 3.84, -4.4), 0, dict(sound="wood", heavy=True, toughness=2.0, voxel=0.24)),
    ("ButtonRed", "fridge/button_red", (-13.6, 5 * S, 5.8), 0, dict(sound="stone", voxel=0.11)), ("ButtonBlue", "fridge/button_blue", (-13.4, 5 * S, -1.9), 20, dict(sound="stone", voxel=0.09)), ("Thimble", "fridge/thimble", (-17.2, 5 * S, -2.2), 0, dict(sound="metal", voxel=0.11)), ("Tape", "fridge/tape_measure", (-17.0, 5 * S, 3.4), 0, dict(sound="stone", voxel=0.09)),
    # 6: the freezer. The ice itself is built in freezer.gd.
    ("FishBox", "fridge/fish_fingers", (13.4, 6 * S, 5.2), -14, dict(sound="paper", voxel=0.13)), ("IceCream", "fridge/ice_cream", (10.6, 6 * S, -5.4), 12, dict(sound="paper", voxel=0.13)), ("IceTray", "fridge/ice_tray", (17.0, 6 * S, 3.2), 80, dict(sound="glass", voxel=0.12)),
    ("Lump", "fridge/foil_lump", (-3.2, 6 * S + 7.2, 4.9), 200, dict(sound="metal", voxel=0.13)),
    # 7: the top. Around the oil over the bottles in the door (see door_rack.gd), and a melon.
    ("OilA", "fridge/oil_tin", (-8.2, Y[7], -4.45), 0, dict(sound="metal", heavy=True, toughness=6, voxel=0.15)), ("OilB", "fridge/oil_tin", (-8.2, Y[7], 0.65), 0, dict(sound="metal", heavy=True, toughness=6, voxel=0.15)),
    ("CheeseTop", "fridge/cheese_slice", (11.82, Y[7] - 1.68, 0.0), 0, dict(sound="plant", voxel=0.1)),
    ("CreamB", "cream_box", (-16.0, Y[7], -5.2), 0, dict(sound="paper", loot="lime")), ("JuiceB", "juice", (-16.4, Y[7], 4.8), 0, dict(sound="paper")), ("MilkTop", "milk_big", (10.6, Y[7], -5.4), 0, dict(sound="paper")),
]
L = ['[gd_scene load_steps=4 format=3]', '', '[ext_resource type="Script" path="res://scripts/level/fridge.gd" id="1"]', '[ext_resource type="Script" path="res://scripts/voxel/voxel_prop.gd" id="2"]',
     '[ext_resource type="PackedScene" path="res://scenes/fridge_light.tscn" id="3"]', '', '[node name="Fridge" type="Node3D"]', 'script = ExtResource("1")', '', '[node name="Light" parent="." instance=ExtResource("3")]', '']
for name, model, p, yaw, o in props:
    # yaw, or (pitch, yaw, roll) for things that lie at an angle
    ax, ay, az = [math.radians(v) for v in (yaw if isinstance(yaw, tuple) else (0, yaw, 0))]
    cx, sx, cy, sy, cz, sz = math.cos(ax), math.sin(ax), math.cos(ay), math.sin(ay), math.cos(az), math.sin(az)
    rows = [[cy * cz + sy * sx * sz, -cy * sz + sy * sx * cz, sy * cx], [cx * sz, cx * cz, -sx], [-sy * cz + cy * sx * sz, sy * sz + cy * sx * cz, cy * cx]]
    basis = ", ".join(str(round(v, 5)) for row in rows for v in row)
    L += [f'[node name="{name}" type="Node3D" parent="."]', f'transform = Transform3D({basis}, {round(p[0], 3)}, {round(p[1], 3)}, {round(p[2], 3)})',
          'script = ExtResource("2")', f'model = "res://assets/props/{model}.vox"', f'voxel_size = {o.get("voxel", 0.2)}']
    if o.get("anchor", 0): L.append(f'anchor = {o["anchor"]}')
    if o.get("toughness", 1.0) != 1.0: L.append(f'toughness = {o["toughness"]}')
    if o.get("heavy"): L.append('heavy = true')
    if o.get("sound", "wood") != "wood": L.append(f'sound = "{o["sound"]}"')
    if o.get("loot"): L.append(f'loot = "{o["loot"]}"')
    if o.get("surface"): L.append(f'surface = "{o["surface"]}"')
    L.append('')
open(OUT, "w").write("\n".join(L)); print("wrote", OUT, len(props), "props")
