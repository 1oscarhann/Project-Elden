"""The sandbox: Phase 1's test layout of Hazel Road, kept exactly as it was
so the smoke test has a playground that never moves. Not part of the story
(the hidden "sandbox" chapter in data/chapters.json). Its lines are in
data/dialogue/sandbox.json.

Lanes: street floor y=0, gardens y=-1000, inside y=-2000."""

NAME = "sandbox"                     # areas/sandbox/
ROOT = "Sandbox"                     # the scene's root node
TITLE = "sandbox"                    # Area.area_name
DIALOGUE = "sandbox"                 # what its triggers, doors and ledges say

CHUNKS = 4
STREET_Y, GARDEN_Y, INSIDE_Y = 0, -1000, -2000

# The terrace: (house number, art, x). Facades are 224 wide; a ginnel (an
# alley through to the backs) is a gap between two of them.
TERRACE = [(2, "facade_h", -148), (4, "facade_i", 76), (6, "facade_d", 300), (8, "facade_e", 588),
           (10, "facade_a", 812), (12, "facade_b", 1036), (14, "facade_c", 1260), (16, "facade_f", 1484),
           (18, "facade_g", 1708), (20, "facade_j", 1932), (22, "facade_k", 2156), (24, "facade_l", 2380),
           (26, "facade_m", 2604)]
# Ginnels: (pair id, x0, x1, garden side: "gate" or ""). Both ends are doors.
GINNELS = [("ginnel", 524, 588, "gate")]
HOME = 1260                          # No. 14: the house you can go into
HOME_BACK_DOOR = True                # its back door opens onto the gardens
LOCKED_DOORS = {12: "boarded"}       # house number: the line it says
STREET_END = (-16, CHUNKS * 768 - 180)

STREET_LIGHTS = [(150, True, False), (700, True, False), (1180, True, True), (1660, True, False),
                 (2150, False, False), (2700, True, False)]
CARS = [("car_hatch", 880), ("car_saloon", 1560), ("car_hatch", 2320)]
DOORWAYS = [8, 10, 12, 16]           # recesses you can press into
PICKUPS = [("bottle", 250, STREET_Y), ("bottle", 1150, STREET_Y), ("brick", 700, GARDEN_Y),
           ("bottle", 1580, GARDEN_Y)]
ZOMBIES = [("pryce", 1450, STREET_Y, 110.0)]

# Street clutter at the kerb:
#   (name, art, left x, w, h, hide) ; hide = (kind, x in the art, pose, sound, feet y)
CLUTTER = [
    ("Bins2", "street/bins", 176, 32, 24, ("bins", 16, "huddle", "", 13)),
    ("BinBags2", "clutter/bin_bags", 210, 26, 12, None),
    ("Sofa", "clutter/sofa", 400, 56, 26, ("sofa", 28, "huddle", "", 12)),
    ("Armchair", "clutter/armchair", 460, 28, 24, None),
    ("BinBags12", "clutter/bin_bags", 1098, 26, 12, None),
    ("Mattress", "clutter/mattress", 1182, 30, 56, ("mattress", 16, "crouch", "", 10)),
    ("Wardrobe", "clutter/wardrobe", 1770, 32, 62, ("wardrobe", 16, "crouch", "creak", 10)),
    ("BinBags18", "clutter/bin_bags", 1806, 26, 12, None),
    ("PoliceSign", "clutter/police_sign", 1938, 18, 26, None),
    ("BusStop", "clutter/bus_stop", 2050, 84, 70, ("shelter", 70, "crouch", "", 10)),
    ("Bins24", "street/bins", 2470, 32, 24, ("bins", 16, "huddle", "", 13)),
    ("BinBags24", "clutter/bin_bags", 2504, 26, 12, None),
]
# Police tape: No. 20 is taped off (a span from the A-board to the bus stop
# flag, and a cross over its door). (x, y from the floor) or None.
TAPE_SPAN = (1956, 12 - 26)
TAPE_DOOR = (1954, -50)
# Litter: (count, seed, x from, x to), never over these x ranges.
LITTER = (46, 2024, -100, 2780)
LITTER_AVOID = [(1318, 1342)]        # the coal hatch
# The line's barriers across the road: (name, x).
BARRIERS = [("BarrierW", -20), ("BarrierE", 2800)]
# Things that block the street: (name, x, refusal line or "").
BLOCKS = []

# Windows lit from inside: (house number, x, y in the facade, w, h, kind, glow, spill or None).
WINDOWS = [(14, 68, 153, 74, 44, "tv", 0.22, None), (14, 80, 70, 48, 46, "candle", 0.26, None),
           (16, 22, 76, 26, 36, "warm", 0.2, 0.4)]
GARDEN_WINDOWS = [(16, 162, 156, 24, 30, "warm", 0.18, 0.35)]

# Gardens: from x0 to x1, behind these houses (the rest are walled off).
GARDEN_X0, GARDEN_X1 = 280, 1960
GARDEN_HOUSES = [6, 8, 10, 12, 14, 16, 18]
FENCES = [812, 1260, 1484, 1708]     # you vault these
# The wall you can't climb from the foot (go via the shed roof), or None:
# (wall x, shed x, bins x on the far side, refusal line).
WALL = (1036, 944, 1062, "wall")
# Thin cold moonlight so the gardens read at all.
MOON_X = [420, 820, 1220, 1620]
GARDEN_PROPS = [("WashingLine", "garden/washing_line", 610, -56), ("Bike", "garden/bike", 1110, -16)]

# Story triggers: (name, x, y, props). Captions from DIALOGUE.
TRIGGERS = [
    ("SayGrate", HOME + 70, STREET_Y, {"sequence": "grate", "reach": (30, 40)}),
    ("SayZombie", 1000, STREET_Y, {"sequence": "first_zombie", "reach": (30, 80)}),
    ("SayGinnel", 556, STREET_Y, {"sequence": "ginnel", "reach": (80, 60)}),
    ("SayMegaphone", 2200, STREET_Y, {"sequence": "megaphone_again", "reach": (40, 80)}),
    ("SayWall", 996, GARDEN_Y, {"sequence": "wall", "reach": (40, 60)}),
    ("SayHome", HOME + 112, INSIDE_Y, {"sequence": "home", "sets_flag": "home", "reach": (208, 60)}),
    ("SayTV", HOME + 132, INSIDE_Y, {"sequence": "tv", "requires_flag": "home", "reach": (50, 60)}),
    ("SayJamie", HOME + 112, INSIDE_Y - 80, {"sequence": "jamies_room", "requires_flag": "home", "reach": (80, 60)}),
]
# Hidden retry checkpoints: (id, x, y, reach).
CHECKPOINTS = []
# People and things standing in the area from the start (the area's Actors):
# (name, actor id in data/actors.json, x, y or None for its usual line, props).
ACTORS = []

SPAWNS = {"start": (110, STREET_Y), "garden": (700, GARDEN_Y), "home": (HOME + 60, INSIDE_Y)}
FOREGROUND_STREET = [("fg/lamppost", 380), ("fg/pole", 860)]
FOREGROUND_GARDEN = [("fg/pole", 640)]
