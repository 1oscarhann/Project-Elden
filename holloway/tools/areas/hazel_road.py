"""Hazel Road: chapter one, "jamie". The prologue's whole level, west to east:

    No. 14 (home: start inside, Jamie with you)
      -> the street: Mr Pryce under the lamp between you and the ginnel
         (a bottle outside the door, another in the kitchen)
      -> the line's cordon across the road at No. 22: the street is shut
      -> ginnel A, between 18 and 20, through to the back gardens
      -> the gardens, made for two: a fence, the wall via the shed roof,
         another fence (Jamie follows your route over all of it)
      -> ginnel B, between 26 and 28: the gate (the scratch)
      -> the end of the road: the evacuation point. Floodlights, the patrol
         4x4, two soldiers, Marsh, the truck with its flood on, the line's
         barrier. The road runs on east into the dark (the truck leaves that way).

Hidden retry checkpoints before (c) (out of the front door), before (d) (the
last garden, before the gate) and before (e) (back on the street, past the
gate). The script's triggers are in TRIGGERS.

Lanes: street floor y=0, gardens y=-1000, inside y=-2000."""

NAME = "hazel_road"
ROOT = "HazelRoad"
TITLE = "hazel road"
DIALOGUE = "ch01_jamie"

CHUNKS = 5
STREET_Y, GARDEN_Y, INSIDE_Y = 0, -1000, -2000

TERRACE = [(10, "facade_a", -148), (12, "facade_b", 76), (14, "facade_c", 300), (16, "facade_f", 524),
           (18, "facade_g", 748),
           (20, "facade_j", 1036), (22, "facade_k", 1260), (24, "facade_l", 1484), (26, "facade_m", 1708),
           (28, "facade_n", 1996), (30, "facade_o", 2220), (32, "facade_p", 2444)]
# The terrace ends at 2668: open ground, the evacuation point.
GINNELS = [("ginnel_a", 972, 1036, "gate"), ("ginnel_b", 1932, 1996, "gate")]
HOME = 300
HOME_BACK_DOOR = False               # its garden isn't on the route: the back door stays shut
LOCKED_DOORS = {}
# The player's road ends at the line's barrier (the solid), but the camera
# sees on down the road, where the truck goes.
STREET_END = (-16, 3332)
CAMERA_STREET = (-20, 3700)

STREET_LIGHTS = [(150, True, False), (640, True, False), (1120, True, True), (1640, True, False),
                 (2150, True, False), (2480, False, False)]
CARS = [("car_hatch", 560), ("car_saloon", 1196), ("car_hatch", 2300)]
DOORWAYS = [16, 18, 22, 28, 30]
PICKUPS = [("bottle", 420, STREET_Y), ("bottle", HOME + 180, INSIDE_Y), ("brick", 1120, GARDEN_Y),
           ("bottle", 1420, GARDEN_Y), ("bottle", 2060, STREET_Y)]
# Mr Pryce, under the lamp at 640, wandering between it and the sofa.
ZOMBIES = [("pryce", 760, STREET_Y, 110.0)]

CLUTTER = [
    ("Bins12", "street/bins", 190, 32, 24, ("bins", 16, "huddle", "", 13)),
    ("BinBags12", "clutter/bin_bags", 224, 26, 12, None),
    ("BinBags16", "clutter/bin_bags", 660, 26, 12, None),
    ("Sofa", "clutter/sofa", 880, 56, 26, ("sofa", 28, "huddle", "", 12)),
    ("Mattress", "clutter/mattress", 1086, 30, 56, ("mattress", 16, "crouch", "", 10)),
    ("Wardrobe", "clutter/wardrobe", 2040, 32, 62, ("wardrobe", 16, "crouch", "creak", 10)),
    ("BinBags28", "clutter/bin_bags", 2076, 26, 12, None),
    ("BusStop", "clutter/bus_stop", 2520, 84, 70, ("shelter", 70, "crouch", "", 10)),
    ("PoliceSign", "clutter/police_sign", 2690, 18, 26, None),
]
TAPE_SPAN = None
TAPE_DOOR = (1058, -50)              # No. 20 is taped shut
LITTER = (64, 2026, -100, 3300)
LITTER_AVOID = [(HOME + 58, HOME + 82)]
BARRIERS = [("BarrierW", -20), ("BarrierE", 3240)]
# The cordon: the line's barrier across the road outside No. 22, a crashed
# car against it. You can't climb it (too high, and it'd rattle): the
# gardens are the way round.
BLOCKS = [("Cordon", 1250, "cordon")]

WINDOWS = [(14, 68, 153, 74, 44, "tv", 0.22, None), (14, 80, 70, 48, 46, "candle", 0.26, None),
           (26, 160, 70, 42, 46, "warm", 0.16, 0.35), (30, 22, 76, 26, 36, "warm", 0.2, 0.4)]
GARDEN_WINDOWS = [(24, 162, 156, 24, 30, "warm", 0.18, 0.35)]

GARDEN_X0, GARDEN_X1 = 760, 2200
GARDEN_HOUSES = [18, 20, 22, 24, 26, 28]
FENCES = [1260, 1708]
WALL = (1484, 1392, 1510, "wall")
MOON_X = [900, 1300, 1700, 2100]
GARDEN_PROPS = [("WashingLine", "garden/washing_line", 1560, -56), ("Bike", "garden/bike", 1130, -16)]

# The script (data/sequences/ch01/, captions in data/dialogue/ch01_jamie.json).
# The opening scene (beats a and b, inside No. 14) is the chapter's own
# "sequence"; these are the rest, in route order.
TRIGGERS = [
    ("SayPryce", 500, STREET_Y, {"sequence": "pryce_seen", "reach": (30, 80)}),
    ("SayCordon", 1150, STREET_Y, {"sequence": "cordon_seen", "reach": (30, 80)}),
    ("SayGardens", 1150, GARDEN_Y, {"sequence": "gardens", "reach": (30, 60)}),
    ("PlayScratch", 1926, GARDEN_Y, {"plays": "ch01/scratch", "reach": (10, 80)}),
    ("SayWorry", 2290, STREET_Y, {"sequence": "worry", "requires_flag": "done_ch01/scratch", "reach": (30, 80)}),
    ("PlayCheckpoint", 2880, STREET_Y, {"plays": "ch01/checkpoint", "reach": (20, 80)}),
]
# No. 14's ways out stay shut until the evacuation's announced (and Jamie
# says why if you try): (flag, line).
HOME_EXIT_LOCK = ("evacuate", "door_locked")
CHECKPOINTS = [("c", HOME + 60, STREET_Y, (60, 80)), ("d", 1800, GARDEN_Y, (30, 80)), ("e", 2110, STREET_Y, (30, 80))]

# The evacuation point. They're there from the start: the floods light the
# end of the road all the way back from the cordon. Two stands tipped in at
# the gap where the soldiers stop people (about 2940), the patrol's
# headlights down the road at whoever's coming.
ACTORS = [
    ("patrol", "patrol", 2720, None, {"facing": -1, "engine_on": False}),
    ("FloodWest", "floodlight", 2810, None, {"aim": 1}),
    ("soldier_a", "soldier_a", 2960, None, {"facing": -1}),
    ("soldier_b", "soldier_b", 3004, None, {"facing": -1}),
    ("marsh", "marsh", 3100, None, {"facing": -1}),
    ("truck", "truck", 3190, None, {"facing": 1, "flood_on": True}),
    ("FloodEast", "floodlight", 3236, None, {"aim": -1}),
]

SPAWNS = {"start": (HOME + 120, INSIDE_Y), "jamie": (HOME + 96, INSIDE_Y), "street": (HOME + 60, STREET_Y),
          "gardens": (1100, GARDEN_Y), "evac": (2900, STREET_Y)}
FOREGROUND_STREET = [("fg/lamppost", 380), ("fg/pole", 860)]
FOREGROUND_GARDEN = [("fg/pole", 640)]
