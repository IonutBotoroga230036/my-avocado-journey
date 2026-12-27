"""Writes scenes/counter.tscn from scratch: everything that stands on the worktop in chapter 5. After that, edit
the scene in Godot; running this again would throw your changes away.

The worktop goes from x = -100 (fridge) to 106 (window) and from z = -14 (tiles) to 14 (the edge). The sink is
between x = -20 and 20, the stove between 27 and 57. See scripts/level/counter.gd. The avocado is 1.7 tall."""
import sys
from build_kids_room_scene import loose, wall, stands, heavy, NORTH, SOUTH, WEST, EAST, FLOOR, CEILING, BACK, LOOSE
OUT = sys.argv[1] if len(sys.argv) > 1 else "../scenes/counter.tscn"
TOP = 1.8  # of the board
props = [
    # name, model, position, yaw, options
    # ------------------------------------------------ where they wait for dinner
    ("Plate", "counter/plate", (-87.0, 0, 0.6), 0, stands(0.30, "glass", toughness=1.6)),
    ("Mill", "counter/mill", (-77.0, 0, -11.0), 0, stands(0.20)),
    ("Napkin", "film/napkin", (-96.0, 0, 10.0), 12, stands(0.24, "paper", surface="soft")),
    ("ForkA", "toys/fork", (-74.6, 0, 9.0), 8, loose(0.16, "metal")),
    ("Garlic", "fine/garlic", (-97.0, 8.0, -14), NORTH, wall("paper", voxel=0.26)),
    ("Towel", "fine/towel", (-79.4, 0, 11.2), 80, stands(0.16, "paper", surface="soft")),
    # ------------------------------------------------ the board
    ("Board", "counter/board", (-50.2, 0, -0.6), 0, stands(0.30, toughness=1.5)),
    ("SkinA", "counter/onion_skin", (-69.6, TOP, 6.8), 30, loose(0.16, "paper")), ("SkinB", "counter/onion_skin", (-47.0, TOP, -9.6), 200, loose(0.16, "paper")), ("SkinC", "counter/onion_skin", (-33.6, TOP, 7.6), 110, loose(0.14, "paper")),
    ("Utensils", "fine/utensils", (-9.0, 17.6, -14), NORTH, wall("metal", voxel=0.25)),
    # ------------------------------------------------ the sink
    ("Tap", "counter/tap", (0.0, 8.2, -14), NORTH, wall("metal", voxel=0.20)),
    ("Drain", "counter/drain", (0.0, -8.0, -3.4), 0, stands(0.25, "metal")),
    ("Soap", "counter/soap", (-13.4, 0, -12.6), 0, stands(0.20, "paper", toughness=2.0)),
    ("SoapB", "counter/soap", (11.6, 0, -12.6), 180, stands(0.17, "paper", toughness=2.0)),
    ("Sponge", "counter/sponge", (-26.6, 0, -11.6), 12, stands(0.20, "paper", surface="soft")),
    # Three boards side by side. As long as they stand there, nobody gets out on this side.
    ("Rack", "counter/dish_rack", (21.0, 0, 0.2), WEST, stands(0.25, "metal")),
    ("DryRed", "counter/dry_red", (21.0, 0.6, -8.2), EAST, stands(0.25, "wood")), ("DryGreen", "counter/dry_green", (21.0, 0.6, 0.1), EAST, stands(0.25, "wood")), ("DryBlue", "counter/dry_blue", (21.0, 0.6, 8.4), EAST, stands(0.25, "wood")),
    # ------------------------------------------------ the stove
    ("SaucerA", "counter/saucer", (25.4, 0, 8.5), 0, stands(0.15, "glass", toughness=2.0)),
    ("Tin", "counter/coffee_tin", (26.2, 0, -9.4), 0, stands(0.22, "metal")),
    ("BurnerA", "counter/burner", (34.5, 0, -7.4), 0, stands(0.25, "metal")), ("BurnerB", "counter/burner", (49.5, 0, -6.6), 0, stands(0.25, "metal")),
    ("BurnerC", "counter/burner", (34.5, 0, 7.4), 0, stands(0.25, "metal")), ("BurnerD", "counter/burner", (49.5, 0, 6.6), 0, stands(0.25, "metal")),
    ("BurnerE", "counter/burner", (34.5, 0, 0.0), 45, stands(0.14, "metal")),
    # ------------------------------------------------ the bread bin, and who lives on top of it
    ("BreadBin", "counter/bread_bin", (64.0, 0, 0.0), WEST, stands(0.25, "metal")),
    ("SpiceRed", "counter/spice_red", (61.6, 13.0, -11.2), 20, stands(0.22, "glass", toughness=0.8)), ("SpiceGreen", "counter/spice_green", (61.2, 13.0, -6.6), 60, stands(0.22, "glass", toughness=0.8)),
    ("SpiceYellow", "counter/spice_yellow", (61.4, 13.0, 11.6), 10, stands(0.22, "glass", toughness=0.8)),
    # ------------------------------------------------ in front of the window
    ("Bowl", "counter/bowl", (78.0, 0, -7.4), 0, stands(0.20, "glass", toughness=2.0)),
    ("Shaker", "counter/salt_shaker", (100.4, 0, -10.6), 0, stands(0.22, "glass", toughness=1.4)),
    ("Toaster", "fine/toaster", (85.4, 0, 11.6), NORTH, stands(0.155, "metal")),
    ("Saucer", "counter/saucer", (74.6, 0, 9.4), 0, stands(0.20, "glass", toughness=2.0)),
    ("HerbA", "fine/herb_a", (103.6, 5.0, 20.0), 20, stands(0.22, "plant")), ("HerbB", "fine/herb_c", (103.6, 5.0, 30.0), 90, stands(0.22, "plant")),
]
if __name__ == "__main__":
    import build_kids_room_scene as base
    base.write(OUT, "Counter", "counter", props)
