"""Writes scenes/kids_room.tscn from scratch. After that, edit the scene in Godot;
running this again would throw your changes away. The room goes from -39 to 39 (x, to the east) and from
-31.5 to 31.5 (z, to the south), just like the kitchen below it. The avocado is 1.7 tall."""
import math, sys
OUT = sys.argv[1] if len(sys.argv) > 1 else "../scenes/kids_room.tscn"
FLOOR, CEILING, BACK, LOOSE = 0, 1, 2, 3
NORTH, SOUTH, WEST, EAST = 0, 180, 90, -90    # which way something on that wall has to look
BED, SHELF, BOOKS, SILL, DESK, DRESSER, WARDROBE, NIGHT = 5.75, 19.05, 20.1, 12.6, 9.0, 8.1, 24.0, 6.6  # how high their tops are
def loose(voxel, sound="wood", **more): return dict(anchor=LOOSE, voxel=voxel, sound=sound, **more)
def wall(sound="wood", **more): return dict(anchor=BACK, sound=sound, **more)
def stands(voxel, sound="wood", **more): return dict(voxel=voxel, sound=sound, **more)
heavy = dict(heavy=True)
props = [
    # name, model, position, yaw, options
    # ------------------------------------------------ west wall: the doll's house, the door
    ("Dollhouse", "room/dollhouse", (-34.6, 0, 12.5), WEST, stands(0.075, toughness=1.6)),
    ("DollBed", "room/doll_bed", (-36.3, 3.84, 16.2), WEST, stands(0.06)),
    ("DollTub", "room/doll_tub", (-35.9, 3.84, 8.9), WEST, stands(0.06, "glass")),
    ("DollTable", "room/doll_table", (-34.6, 0.40, 15.3), WEST, stands(0.06)),
    ("DollPlate", "room/doll_plate", (-34.6, 1.48, 15.3), WEST, loose(0.06, "glass")),
    ("DollChairA", "room/doll_chair", (-34.6, 0.40, 16.9), 180, loose(0.06)),
    ("DollStove", "room/doll_stove", (-36.4, 0.40, 9.2), WEST, stands(0.06, "metal")),
    ("Door", "room/door_room", (-39.5, 11.85, -18.9), WEST, wall(toughness=1.2)),
    ("DoorFrame", "room/door_frame", (-39.0, 12.6, -18.9), WEST, wall(toughness=2.0)),
    ("PosterProject", "room/poster_project", (-39.0, 19.0, 3.6), WEST, wall("paper", voxel=0.12)),
    ("ToyChest", "room/toy_chest", (-32.2, 0, 28.2), SOUTH, dict(heavy)),
    ("Ball", "room/ball_big", (-26.0, 0, -9.0), 20, loose(0.085, "paper")),
    # ------------------------------------------------ south wall: the bed and everything around it
    ("PosterMoon", "room/poster_moon", (-24.6, 14.6, 31.5), SOUTH, wall("paper", voxel=0.12)),
    ("Bed", "room/bed", (-4.0, 0, 25.5), SOUTH, dict(heavy, toughness=1.3)),
    ("Blanket", "room/blanket", (-6.25, 0.55, 24.7), SOUTH, stands(0.15, "paper", toughness=1.2)),
    ("Pillow", "room/pillow", (5.3, BED, 25.6), 3, stands(0.15, "paper")),
    ("Puppy", "room/puppy", (0.6, BED + 0.28, 24.0), 205, stands(0.055, "paper", toughness=60.0)),  # nothing in this game may hurt the puppy
    ("BedBooks", "fine/books", (-10.6, 0, 16.6), 8, dict(anchor=FLOOR, voxel=0.15, sound="paper")),  # one more story. Just one
    ("Chair", "fine/chair", (-22.6, 0, 26.2), 96, dict(anchor=LOOSE)),  # for bedtime stories. Not at the desk: nobody should get up there that easily
    ("Nightstand", "room/nightstand", (13.4, 0, 27.9), SOUTH, dict(toughness=1.2)),
    ("TackTin", "room/tack_tin", (12.0, NIGHT, 26.8), 0, stands(0.07)),  # plastic, or the magnet would pull him there
    ("AlarmClock", "fine/egg_timer", (15.2, NIGHT, 29.2), 170, loose(0.10, "metal")),
    ("ShelfLong", "room/shelf_long", (-1.0, 18.0, 31.5), SOUTH, wall(toughness=1.6)),
    ("Rocket", "room/rocket", (-11.4, SHELF, 29.3), 0, stands(0.06, "metal", toughness=1.4)),
    ("Astronaut", "room/astronaut", (-6.4, SHELF, 29.2), SOUTH, stands(0.06, "paper", toughness=60.0)),
    ("ShelfBooks", "fine/books", (-1.6, SHELF, 29.4), 84, loose(0.11, "paper")),
    ("Shoe", "room/shoe", (7.4, SHELF, 29.2), 0, stands(0.066, "glass", toughness=0.8)),
    ("Bookshelf", "room/bookshelf", (28.5, 0, 28.3), SOUTH, dict(heavy, toughness=1.4)),
    ("Lunchbox", "room/lunchbox", (23.0, BOOKS, 28.0), SOUTH, stands(0.10, "metal", toughness=2.0)),
    ("BooksOnTop", "fine/books", (29.6, BOOKS, 28.6), 95, loose(0.12, "paper")),
    ("ToyPiano", "room/toy_piano", (-23.6, 0, 20.4), 180, stands(0.12, toughness=1.6)),
    # ------------------------------------------------ east wall: the window
    ("Sill", "room/sill_deep", (39.0, 12.225, 2.0), EAST, wall("stone", toughness=2.4)),
    ("Radiator", "fine/radiator", (38.1, 0, 3.0), EAST, dict(sound="metal", toughness=2.0)),
    ("CurtainNorth", "room/curtain_stars", (38.95, 18.6, -15.8), EAST, wall("paper", voxel=0.16)),
    ("CurtainSouth", "room/curtain_stars", (38.95, 18.6, 20.2), EAST, wall("paper", voxel=0.16)),
    ("CurtainRod", "fine/curtain_rod", (39.0, 25.4, 2.0), EAST, wall()),
    ("SillPlant", "fine/herb_b", (37.2, SILL, -11.4), 20, loose(0.13, "plant")),
    ("SillPlantB", "room/cactus_dead", (36.9, SILL, 11.2), 160, loose(0.11, "plant")),  # and that was a cactus
    # ------------------------------------------------ north wall: desk, hamster, wardrobe
    ("Desk", "room/desk", (26.5, 0, -25.8), 0, dict(heavy, toughness=1.3)),
    ("DeskLamp", "room/desk_lamp", (34.4, DESK, -27.6), 180, stands(0.085, "metal")),
    ("Notebook", "room/notebook", (25.6, DESK, -24.4), -6, stands(0.10, "paper")),
    ("Globe", "room/globe", (17.8, DESK, -23.6), 40, loose(0.13)),
    ("PencilCup", "room/pencil_cup", (30.4, DESK, -28.8), 0, loose(0.085, "metal")),
    ("Scissors", "room/scissors", (31.6, DESK, -23.0), 60, loose(0.075, "metal")),
    ("DeskBooks", "fine/books", (19.4, DESK, -28.6), 100, loose(0.12, "paper")),
    ("PinBoard", "room/pin_board", (24.4, 19.6, -31.5), NORTH, wall("paper", voxel=0.14)),
    ("DrawingHamster", "room/drawing_hamster", (11.8, 15.6, -31.5), NORTH, wall("paper", voxel=0.12)),
    ("Dresser", "room/dresser", (-1.0, 0, -26.8), 0, dict(heavy, toughness=1.3)),
    ("CageTray", "room/cage_tray", (-3.4, DRESSER, -27.0), 0, stands(0.12, "glass", toughness=2.4)),
    ("CageBars", "room/cage_bars", (-3.4, DRESSER + 1.5, -27.0), 0, stands(0.12, "metal", toughness=2.6)),
    ("CageHouse", "room/cage_house", (0.6, DRESSER + 1.2, -28.2), 0, stands(0.10)),
    ("MoonLamp", "room/moon_lamp", (6.9, DRESSER, -29.0), 0, stands(0.085, "glass")),
    ("Wardrobe", "room/wardrobe", (-26.0, 0, -28.35), 0, dict(heavy, toughness=1.4)),
    ("Laundry", "fine/laundry_basket", (-14.6, 0, -28.7), 0, stands(0.11, "paper", surface="soft")),  # nobody should get stuck in that corner
    ("Suitcase", "room/suitcase", (-31.0, WARDROBE, -29.2), 8, loose(0.09, "wood")),
    # ------------------------------------------------ on the floor
    ("BlockA", "fine/block_a", (-19.0, 0, 3.0), 4, loose(0.15)), ("BlockV", "fine/block_v", (-19.0, 2.1, 3.0), -6, loose(0.15)), ("BlockO", "fine/block_o", (-19.0, 4.2, 3.0), 3, loose(0.15)),
    ("BlockC", "fine/block_c", (-19.1, 6.3, 3.0), 8, loose(0.15)), ("BlockA2", "fine/block_a", (-19.0, 8.4, 3.1), -4, loose(0.15)), ("BlockD", "fine/block_d", (-19.0, 10.5, 3.0), 6, loose(0.15)), ("BlockO2", "fine/block_o", (-19.0, 12.6, 3.0), -3, loose(0.15)),
    ("Pin1", "toys/pin", (20.0, 0.15, 2.0), 0, loose(0.07)), ("Pin2", "toys/pin", (22.2, 0.15, 0.6), 0, loose(0.07)), ("Pin3", "toys/pin", (22.2, 0.15, 3.4), 0, loose(0.07)), ("Pin4", "toys/pin", (24.4, 0.15, -0.8), 0, loose(0.07)), ("Pin5", "toys/pin", (24.4, 0.15, 2.0), 0, loose(0.07)), ("Pin6", "toys/pin", (24.4, 0.15, 4.8), 0, loose(0.07)),
    ("CarRed", "fine/toy_car", (-24.6, 0, 9.0), 100, loose(0.085, "metal")),
    ("CarB", "fine/toy_car", (12.0, 0.15, -7.8), 0, loose(0.08, "metal")), ("CarC", "fine/toy_car", (-1.9, 0.15, 3.6), 92, loose(0.08, "metal")), ("CarD", "fine/toy_car", (31.0, 0, -8.6), 40, loose(0.08, "metal")),
    ("LensBooks", "fine/books", (8.6, 0.15, -3.6), 92, dict(anchor=FLOOR, voxel=0.13, sound="paper", toughness=60.0)),  # without these two there is no popcorn
    ("Magnifier", "room/magnifier", (9.0, 0.15, -2.2), -62, stands(0.08, "metal", toughness=60.0)),
    ("CrayonRed", "room/crayon_red", (-10.4, 0, -9.8), 24, loose(0.09)), ("CrayonBlue", "room/crayon_blue", (30.6, 0, 14.0), 70, loose(0.09)), ("CrayonGreen", "room/crayon_green", (16.0, 0, 16.4), -12, loose(0.09)), ("CrayonYellow", "room/crayon_yellow", (-14.6, 0, 11.4), -40, loose(0.09)),
    ("KernelBag", "room/kernel_bag", (14.4, 0.15, 8.4), 150, stands(0.09, "paper")),
    ("Slippers", "fine/slippers", (12.6, 0, 20.4), 10, loose(0.11, "paper", surface="soft")),
    ("Mobile", "room/mobile", (9.0, 28.05, 0.0), 20, dict(anchor=CEILING, voxel=0.12)),
]
def write(out, title, name, props):
    L = ['[gd_scene load_steps=4 format=3]', '',
         f'[ext_resource type="Script" path="res://scripts/level/{name}.gd" id="1"]',
         '[ext_resource type="Script" path="res://scripts/voxel/voxel_prop.gd" id="2"]',
         f'[ext_resource type="PackedScene" path="res://scenes/{name}_light.tscn" id="3"]', '',
         f'[node name="{title}" type="Node3D"]', 'script = ExtResource("1")', '',
         '[node name="Light" parent="." instance=ExtResource("3")]', '']
    for prop, model, p, yaw, o in props:
        a = math.radians(yaw); c, s = round(math.cos(a), 5), round(math.sin(a), 5)
        L += [f'[node name="{prop}" type="Node3D" parent="."]',
              f'transform = Transform3D({c}, 0, {s}, 0, 1, 0, {-s}, 0, {c}, {p[0]}, {p[1]}, {p[2]})',
              'script = ExtResource("2")', f'model = "res://assets/props/{model}.vox"', f'voxel_size = {o.get("voxel", 0.15)}']
        if o.get("anchor", 0): L.append(f'anchor = {o["anchor"]}')
        if o.get("toughness", 1.0) != 1.0: L.append(f'toughness = {o["toughness"]}')
        if o.get("heavy"): L.append('heavy = true')
        if o.get("sound", "wood") != "wood": L.append(f'sound = "{o["sound"]}"')
        if o.get("loot"): L.append(f'loot = "{o["loot"]}"')
        if o.get("surface"): L.append(f'surface = "{o["surface"]}"')
        L.append('')
    open(out, "w").write("\n".join(L))
    print("wrote", out, len(props), "props")


if __name__ == "__main__":
    write(OUT, "KidsRoom", "kids_room", props)
