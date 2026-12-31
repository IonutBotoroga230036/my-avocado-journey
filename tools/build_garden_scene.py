"""Writes scenes/garden.tscn from scratch: everything that stands around outside in chapter 6. After that, edit
the scene in Godot; running this again would throw your changes away.

x goes from the living room (0) to the garden wall in the east (140), z from the kitchen (0) to the wall in the south
(132). The terrace is 79 x 36 and lies 2.4 above the grass. See scripts/level/garden.gd. The avocado is 1.7 tall."""
import sys
from build_kids_room_scene import loose, wall, stands, heavy, NORTH, SOUTH, WEST, EAST, FLOOR, CEILING, BACK, LOOSE
OUT = sys.argv[1] if len(sys.argv) > 1 else "../scenes/garden.tscn"
T = 2.4  # the terrace
props = [
    # name, model, position, yaw, options
    # ------------------------------------------------ the terrace
    ("PotBig", "garden/pot_big", (7.4, T, 18.4), 0, stands(0.20, "stone")),
    ("BackDoor", "fine/back_door", (52.05, T + 12.45, 0.0), 0, wall("wood", voxel=0.15)),
    ("Lavender", "garden/pot_lavender", (4.6, T, 32.2), 0, stands(0.18, "stone")), ("Tulips", "garden/pot_tulips", (21.0, T, 4.6), 0, stands(0.18, "stone")),
    ("BallA", "garden/pot_ball", (40.4, T, 4.6), 0, stands(0.17, "stone")), ("BallB", "garden/pot_ball", (69.6, T, 4.6), 90, stands(0.17, "stone")),
    ("Wellies", "garden/wellies", (74.6, T, 6.4), 20, stands(0.12, "paper")),
    ("Table", "garden/garden_table", (62.0, T, 22.0), 0, stands(0.24)), ("Parasol", "garden/parasol", (62.0, T, 22.0), 11, stands(0.30, "paper", toughness=1.3)),
    ("ChairA", "garden/garden_chair", (48.4, T, 23.6), 76, stands(0.15, "wood")), ("ChairB", "garden/garden_chair", (66.6, T, 9.8), 6, stands(0.15, "wood")),
    ("Lantern", "garden/lantern", (58.6, T + 9.12, 19.4), 20, loose(0.14, "metal")),
    ("Can", "garden/watering_can", (74.0, T, 30.6), 200, loose(0.11, "metal")),
    # ------------------------------------------------ the lawn
    ("Castle", "garden/sandcastle", (18.4, 0.5, 56.0), 10, stands(0.20, "stone", toughness=0.8)), ("Bucket", "garden/bucket", (26.4, 0.5, 49.6), 0, loose(0.12, "paper")),
    ("Gnome", "garden/gnome", (15.6, 0, 99.0), 90, stands(0.09, "stone")),
    ("MoleA", "garden/molehill", (44.0, -0.2, 63.0), 0, stands(0.20, "plant", toughness=0.7)), ("MoleB", "garden/molehill", (80.6, -0.2, 72.0), 80, stands(0.24, "plant", toughness=0.7)), ("MoleC", "garden/molehill", (66.4, -0.2, 88.6), 170, stands(0.18, "plant", toughness=0.7)),
    ("Rock1", "garden/rock", (19.4, -0.7, 88.4), 0, stands(0.22, "stone")), ("Rock2", "garden/rock", (48.4, -0.8, 88.0), 90, stands(0.24, "stone")), ("Rock3", "garden/rock", (48.8, -0.8, 108.0), 200, stands(0.22, "stone")), ("Rock4", "garden/rock", (19.6, -0.9, 108.4), 30, stands(0.24, "stone")),
    ("Rock5", "garden/rock", (30.0, -1.3, 86.6), 60, stands(0.17, "stone")), ("Rock6", "garden/rock", (40.6, -1.3, 109.6), 10, stands(0.17, "stone")), ("Rock7", "garden/rock", (49.8, -1.2, 97.6), 130, stands(0.18, "stone")), ("Rock8", "garden/rock", (36.4, -1.4, 86.2), 250, stands(0.16, "stone")),
    ("PoleA", "garden/line_pole", (62.0, 0, 111.0), 90, stands(0.22, "metal", toughness=2.0)), ("PoleB", "garden/line_pole", (98.0, 0, 114.0), 90, stands(0.22, "metal", toughness=2.0)),
    ("Pumpkin", "garden/pumpkin", (81.6, 0, 88.6), 0, stands(0.18, "plant")), ("PumpkinB", "garden/pumpkin", (87.0, 0, 86.6), 60, stands(0.13, "plant")), ("PumpkinC", "garden/pumpkin", (80.6, 0, 95.6), 130, stands(0.15, "plant")),
    ("TomA", "garden/tomato_plant", (92.0, 0, 87.4), 0, stands(0.17, "plant", toughness=0.7)), ("TomB", "garden/tomato_plant", (99.0, 0, 87.4), 60, stands(0.17, "plant", toughness=0.7)), ("TomC", "garden/tomato_plant", (106.0, 0, 87.4), 120, stands(0.17, "plant", toughness=0.7)),
    ("SaladA", "garden/salad", (89.0, 0, 96.4), 0, stands(0.19, "plant")), ("SaladB", "garden/salad", (94.6, 0, 96.8), 40, stands(0.19, "plant")), ("SaladC", "garden/salad", (100.2, 0, 96.4), 90, stands(0.19, "plant")), ("SaladD", "garden/salad", (105.8, 0, 96.6), 130, stands(0.19, "plant")),
    ("CarrotA", "garden/carrot_top", (87.4, 0, 101.4), 0, stands(0.15, "plant")), ("CarrotB", "garden/carrot_top", (91.6, 0, 101.4), 70, stands(0.15, "plant")), ("CarrotC", "garden/carrot_top", (95.8, 0, 101.4), 130, stands(0.15, "plant")), ("CarrotD", "garden/carrot_top", (100.0, 0, 101.4), 200, stands(0.15, "plant")),
    ("LampA", "garden/solar_lamp", (48.6, 0, 46.0), 0, stands(0.14, "metal")), ("LampB", "garden/solar_lamp", (72.0, 0, 55.0), 0, stands(0.14, "metal")), ("LampC", "garden/solar_lamp", (92.6, 0, 70.0), 0, stands(0.14, "metal")), ("LampD", "garden/solar_lamp", (113.0, 0, 93.0), 0, stands(0.14, "metal")),
    ("Compost", "garden/compost", (125.0, 0, 116.0), 180, stands(0.28)),
    # ------------------------------------------------ up in the tree
    ("Birdhouse", "garden/birdhouse", (72.6, 29.4, 46.6), 96, stands(0.13)),
]
if __name__ == "__main__":
    import build_kids_room_scene as base
    base.write(OUT, "Garden", "garden", props)
