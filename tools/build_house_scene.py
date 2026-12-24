"""Writes scenes/house.tscn from scratch: everything that stands on the landing, in the bathroom, on the stairs
and in the hall. After that, edit the scene in Godot; running this again would throw your changes away.

Where the walls are is in scripts/level/house.gd. The landing goes from x = -96 (stairs) to -39.45 (kid's room) and
from z = -31.5 to -6.3. The bathroom is south of it, from x = -120 to -78 and from z = -5.4 to 24.6. The hall lies
31.05 lower, right under the landing. The avocado is 1.7 tall."""
import sys
from build_kids_room_scene import loose, wall, stands, heavy, NORTH, SOUTH, WEST, EAST, FLOOR, CEILING, BACK, LOOSE
OUT = sys.argv[1] if len(sys.argv) > 1 else "../scenes/house.tscn"
HALL, PLATFORM = -31.05, -31.05 / 13 * 7
SHELF = 13.44  # the glass one in the bathroom
props = [
    # name, model, position, yaw, options
    # ------------------------------------------------ the landing
    ("Gate", "house/gate", (-95.6, 0, -24.9), 90, stands(0.125, "metal", toughness=60.0)),
    ("Banister", "house/banister", (-95.6, 0, -12.3), 90, stands(0.11, toughness=3.0)),
    ("Console", "house/console", (-72.0, 0, -29.6), NORTH, stands(0.12, toughness=1.2)),
    ("Radio", "fine/radio", (-73.4, 9.36, -30.0), NORTH, loose(0.10)),
    ("Dock", "house/dock", (-72.0, 0, -30.2), NORTH, stands(0.10, "metal", toughness=3.0)),
    ("MomDoor", "house/door", (-53.0, 11.85, -5.8), SOUTH, wall(toughness=60.0)),
    ("MomFrame", "room/door_frame", (-53.0, 12.6, -6.3), SOUTH, wall(toughness=3.0)),
    ("BathFrame", "room/door_frame", (-88.05, 12.6, -6.3), SOUTH, wall(toughness=60.0)),
    ("KidFrame", "room/door_frame", (-39.45, 12.6, -18.9), EAST, wall(toughness=60.0)),
    ("PhotoFamily", "fine/photo_family", (-61.6, 15.4, -31.5), NORTH, wall()),
    ("PhotoSea", "fine/photo_sea", (-54.4, 16.6, -31.5), NORTH, wall()),
    ("PhotoCat", "fine/photo_cat", (-47.8, 15.0, -31.5), NORTH, wall()),
    ("Drawing", "fine/child_drawing", (-85.0, 15.6, -31.5), NORTH, wall("paper", voxel=0.12)),
    ("PrintSouth", "fine/print_avocado", (-67.0, 15.8, -6.3), SOUTH, wall()),
    ("Laundry", "fine/laundry_basket", (-73.6, 0, -9.4), 4, stands(0.12, "paper", surface="soft")),
    ("Sock", "fine/sock", (-68.4, 0, -11.2), 40, loose(0.10, "paper", surface="soft")),
    ("LampUp", "fine/lamp", (-69.0, 28.05, -18.9), 0, dict(anchor=CEILING, sound="metal")),
    # The pins. He had a lot of time.
    ("Pin1", "house/vase_b", (-82.6, 0, -18.9), 0, loose(0.09, "glass")),
    ("Pin2", "house/vase_a", (-85.3, 0, -20.4), 20, loose(0.09, "glass")), ("Pin3", "house/vase_c", (-85.3, 0, -17.4), -14, loose(0.09, "glass")),
    ("Pin4", "house/vase_d", (-88.0, 0, -21.9), 0, loose(0.09, "glass")), ("Pin5", "house/vase_a", (-88.0, 0, -18.9), 70, loose(0.09, "glass")), ("Pin6", "house/vase_b", (-88.0, 0, -15.9), 30, loose(0.09, "glass")),
    # ------------------------------------------------ the bathroom
    ("BathFrameIn", "room/door_frame", (-88.05, 12.6, -5.4), NORTH, wall(toughness=60.0)),
    ("Tub", "house/tub", (-101.8, 0, 18.2), 0, dict(heavy, sound="stone", toughness=60.0)),
    ("TubTap", "house/tub_tap", (-101.8, 12.6, 24.6), SOUTH, wall("metal", voxel=0.10)),
    ("Shelf", "house/shelf_bath", (-120.0, SHELF - 0.24, 14.6), WEST, wall("glass", voxel=0.12, toughness=60.0)),
    ("Duck", "house/duck", (-118.0, SHELF, 7.2), -50, stands(0.09, "paper", toughness=60.0)),
    ("Powder", "house/powder", (-117.5, SHELF, 11.0), WEST, stands(0.10, "paper", toughness=0.8)),
    ("Shampoo", "house/shampoo", (-80.0, 10.2, 9.8), -80, loose(0.10, "paper")),
    ("Bubbles", "house/bubbles", (-80.2, 10.2, 14.2), -100, loose(0.10, "paper")),
    ("Curtain", "house/curtain_shower", (-91.6, 1.0, 11.6), 0, stands(0.15, "paper", toughness=60.0)),
    ("Vanity", "house/vanity", (-81.4, 0, 12.0), EAST, dict(heavy, sound="stone", toughness=1.6)),
    ("Soap", "fine/soap", (-80.2, 10.2, 7.4), -70, loose(0.10, "paper")),
    ("Cup", "fine/glass", (-80.2, 10.2, 17.0), 0, loose(0.10, "glass")),
    ("FishPicture", "fine/photo_sea", (-78.0, 17.4, 12.0), EAST, wall()),
    ("Toilet", "house/toilet", (-111.4, 0, -0.75), 0, dict(heavy, sound="stone", toughness=1.6)),
    ("PaperA", "house/paper_roll", (-116.8, 0, -3.4), 0, loose(0.10, "paper")), ("PaperB", "house/paper_roll", (-116.8, 2.2, -3.4), 40, loose(0.10, "paper")), ("PaperC", "house/paper_roll", (-116.7, 4.4, -3.3), 0, loose(0.10, "paper")),
    ("TowelRail", "house/towel_rail", (-101.2, 12.4, -5.4), NORTH, wall("paper", voxel=0.12)),
    ("Scale", "house/scale_bath", (-98.4, 0, -1.6), 0, stands(0.12, "metal", toughness=2.0)),
    ("Mat", "house/bath_mat", (-106.0, 0, 7.4), 0, stands(0.15, "paper", surface="soft")),
    ("StepKid", "house/step_kid", (-95.4, 0, 8.5), 180, stands(0.15, toughness=60.0)),
    ("LampBath", "fine/lamp", (-99.0, 28.05, 6.0), 0, dict(anchor=CEILING, sound="metal")),
    # ------------------------------------------------ the stairs
    ("Rail", "house/rail_slope", (-103.5, -31.05 / 13 * 6, -18.05), 0, stands(0.15, toughness=60.0)),
    ("PlantBig", "house/plant_big", (-119.2, PLATFORM, -27.9), 0, stands(0.12, "stone", toughness=0.9)),
    ("PhotoStairs", "fine/photo_family", (-111.0, -2.0, -31.5), NORTH, wall()),
    ("PhotoStairs2", "fine/photo_cat", (-104.0, 2.6, -31.5), NORTH, wall()),
    # ------------------------------------------------ the hall
    ("FrontDoor", "house/front_door", (-52.0, HALL + 12.3, -31.5), NORTH, wall(toughness=60.0)),
    ("FrontFrame", "room/door_frame", (-52.0, HALL + 13.4, -31.5), NORTH, wall(voxel=0.16, toughness=60.0)),
    ("Doormat", "fine/doormat", (-52.0, HALL, -27.4), 0, dict(sound="paper", surface="soft")),
    ("Letters", "house/letters", (-54.6, HALL + 0.45, -28.4), 18, loose(0.10, "paper")),
    ("CoatRack", "fine/coat_rack", (-69.0, HALL + 15.4, -31.5), NORTH, wall("paper")),
    ("ShoeBench", "house/shoe_bench", (-69.0, HALL, -29.2), 0, stands(0.15, toughness=0.9)),
    ("SneakerRed", "house/sneaker_red", (-66.0, HALL + 6.3, -29.0), 60, loose(0.11, "paper")),
    ("SneakerRed2", "house/sneaker_red", (-64.6, HALL, -25.0), 200, loose(0.11, "paper")),
    ("SneakerBlue", "house/sneaker_blue", (-72.6, HALL + 6.3, -29.4), 96, loose(0.09, "paper")),
    ("Boots", "fine/boots", (-73.0, HALL + 0.0, -24.6), 160, loose(0.12, "paper")),
    ("Umbrellas", "house/umbrella_stand", (-80.6, HALL, -29.0), 0, stands(0.12, "metal", toughness=0.7)),
    ("LivingDoor", "house/door", (-84.0, HALL + 11.85, -5.8), SOUTH, wall(toughness=60.0)),
    ("LivingFrame", "room/door_frame", (-84.0, HALL + 12.6, -6.3), SOUTH, wall(toughness=60.0)),
    ("SideboardHall", "fine/sideboard", (-62.0, HALL, -9.4), 90, dict(heavy, toughness=0.9)),
    ("KeyRack", "fine/key_rack", (-62.0, HALL + 15.0, -6.3), SOUTH, wall("metal")),
    ("PhotoHall", "fine/photo_sea", (-71.4, HALL + 16.0, -6.3), SOUTH, wall()),
    ("PlantHall", "fine/plant", (-43.6, HALL, -10.4), 0, stands(0.12, "plant", toughness=0.8)),
    ("SchoolBag", "house/school_bag", (-43.4, HALL, -27.6), -70, stands(0.13, "paper", toughness=0.9)),
    ("Skateboard", "house/skateboard", (-88.4, HALL, -27.6), 12, loose(0.12)),
    ("ClockHall", "fine/wall_clock", (-39.45, HALL + 18.0, -18.9), EAST, wall("glass")),
    ("LampHall", "fine/lamp", (-68.0, HALL + 28.05, -18.9), 0, dict(anchor=CEILING, sound="metal")),
]
if __name__ == "__main__":
    import build_kids_room_scene as base
    base.write(OUT, "House", "house", props)
