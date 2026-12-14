"""hold my hand colour ramps, dark -> light.

The rule: everything is muted and desaturated EXCEPT red. Red is the only
saturated colour in the game (blood, wounds, the line's armbands), so it always
reads as wrong. Lights (sodium, firelight, floodlights) are warm or cold but
never loud; the post_fx shader keeps red and pulls the rest further down.

Ramps are grouped by region. Only TOWN and ESTATE are used in Phase 1; the
others are here so every area of the journey is drawn from the same table.
"""
from .core import Ramp

OUTLINE = (6, 7, 9)

# ----------------------------------------------------------------- red (only)
RED = Ramp((64, 10, 12), (104, 16, 18), (148, 24, 24), (192, 36, 32))
BLOOD_DRY = Ramp((34, 12, 12), (54, 16, 16), (76, 20, 20))

# ------------------------------------------------------- town at night
# Wet tarmac, concrete, sodium-amber streetlights.
TARMAC = Ramp((9, 10, 13), (13, 15, 19), (18, 21, 26), (25, 29, 35), (34, 39, 46))
TARMAC_SHEEN = Ramp((30, 32, 36), (52, 50, 46), (86, 76, 58))      # sodium caught in puddles
PAVEMENT = Ramp((22, 22, 23), (30, 30, 31), (40, 40, 40), (52, 51, 50), (66, 65, 62))
KERB = Ramp((34, 34, 34), (50, 49, 47), (70, 68, 64))
ROAD_LINE = Ramp((70, 70, 66), (98, 96, 88))
SODIUM = Ramp((96, 60, 24), (156, 104, 44), (208, 156, 78), (238, 204, 132))
LAMP_METAL = Ramp((12, 14, 15), (19, 23, 24), (29, 34, 34), (42, 48, 47), (58, 64, 62))
NIGHT_SKY = Ramp((5, 6, 9), (8, 9, 14), (11, 13, 20), (15, 18, 27), (20, 24, 34))
CLOUD = Ramp((14, 16, 22), (20, 23, 30), (27, 30, 38))
SKYLINE = Ramp((3, 4, 6), (6, 7, 10), (9, 10, 14))
WINDOW_DARK = Ramp((7, 9, 12), (12, 15, 19), (19, 23, 28), (30, 35, 42))
WINDOW_LIT = Ramp((66, 54, 36), (112, 94, 62), (160, 138, 94), (196, 176, 128))
WINDOW_TV = Ramp((36, 46, 58), (60, 76, 92), (96, 116, 132))
CAR_PAINT = [
    Ramp((16, 19, 23), (24, 29, 35), (34, 41, 48), (48, 56, 64), (66, 74, 80)),    # gunmetal
    Ramp((22, 17, 17), (33, 25, 24), (46, 34, 32), (60, 46, 42), (76, 60, 54)),    # old maroon, faded brown
    Ramp((44, 45, 44), (62, 63, 60), (82, 82, 78), (104, 104, 98), (124, 122, 114)),  # dirty white
    Ramp((14, 18, 26), (21, 27, 37), (30, 37, 50), (42, 50, 64), (58, 66, 80)),    # navy (chapter two's jam)
    Ramp((36, 38, 40), (52, 55, 57), (72, 75, 76), (94, 96, 96), (116, 118, 116)),  # silver gone dull
    Ramp((16, 21, 18), (23, 30, 25), (32, 41, 34), (44, 54, 45), (58, 68, 58)),    # bottle green
]
CAR_GLASS = Ramp((6, 8, 10), (10, 13, 16), (18, 22, 26), (40, 46, 52))
TYRE = Ramp((8, 8, 9), (14, 14, 15), (24, 24, 25))
CHROME = Ramp((40, 42, 44), (70, 72, 72), (110, 110, 106))
BIN = Ramp((12, 18, 14), (18, 26, 20), (26, 36, 28), (36, 48, 38))          # council wheelie bin

# ------------------------------------------------------- street clutter
SOFA = Ramp((30, 27, 21), (43, 39, 31), (58, 53, 42), (75, 68, 54), (92, 84, 67))   # tired dralon
MATTRESS = Ramp((46, 46, 43), (62, 61, 56), (78, 76, 69), (94, 91, 82))
STAIN = Ramp((36, 31, 22), (48, 41, 29))                                          # tea, damp: never red
BIN_BAG = Ramp((5, 6, 7), (10, 11, 13), (17, 19, 22), (30, 33, 38))
TAPE_BLUE = Ramp((28, 34, 46), (40, 48, 64))       # police tape, muted: red stays the only loud colour
TAPE_WHITE = Ramp((104, 106, 104), (132, 134, 130))
POSTER = Ramp((30, 32, 36), (46, 48, 52), (64, 66, 68), (84, 84, 82))
FOREGROUND = Ramp((3, 4, 6), (6, 7, 10), (26, 23, 20), (44, 37, 29))              # silhouettes in front; warm rim

# ------------------------------------------------- estates / back gardens
BRICK = Ramp((34, 26, 24), (46, 35, 31), (59, 45, 39), (73, 56, 48), (88, 68, 58))
BRICK_DARK = Ramp((22, 18, 17), (30, 24, 22), (40, 32, 29))
MORTAR = Ramp((30, 30, 30), (42, 41, 39), (56, 54, 50))
SLATE = Ramp((12, 13, 16), (17, 19, 23), (24, 27, 32), (33, 37, 43))
UPVC = Ramp((52, 54, 54), (74, 76, 74), (98, 99, 96), (120, 120, 116))        # dingy white frames
DOOR_PAINT = [
    Ramp((16, 21, 23), (24, 31, 33), (34, 43, 45), (46, 56, 58)),     # dark teal
    Ramp((26, 22, 18), (38, 32, 26), (52, 44, 36), (66, 56, 46)),     # brown
    Ramp((20, 20, 24), (30, 30, 36), (42, 42, 50), (56, 56, 64)),     # navy-grey
]
FENCE_WOOD = Ramp((24, 19, 15), (34, 27, 20), (46, 36, 27), (59, 47, 35), (74, 59, 44))
DEAD_GRASS = Ramp((24, 25, 18), (34, 34, 23), (45, 44, 30), (58, 55, 38), (72, 67, 46))
SOIL = Ramp((11, 10, 8), (16, 14, 11), (22, 19, 15), (30, 26, 20))
PAVING = Ramp((28, 28, 27), (38, 37, 35), (49, 48, 45), (61, 59, 55))
SHED_FELT = Ramp((10, 11, 12), (16, 17, 18), (24, 25, 26))
PEBBLEDASH = Ramp((44, 43, 40), (58, 56, 52), (72, 70, 64), (88, 85, 78))

# -------------------------------------------------- house interiors
WALLPAPER = Ramp((34, 32, 28), (46, 43, 38), (59, 55, 48), (72, 67, 58), (86, 80, 69))   # nicotine floral
WALLPAPER_COLD = Ramp((26, 30, 32), (35, 40, 43), (46, 52, 55), (58, 65, 68))         # bedroom
PLASTER = Ramp((40, 39, 36), (54, 52, 48), (70, 67, 61), (86, 82, 74))
FLOORBOARD = Ramp((22, 17, 13), (31, 24, 18), (42, 33, 24), (54, 43, 31), (67, 53, 39))
CARPET = Ramp((24, 22, 25), (32, 30, 33), (42, 39, 43), (54, 50, 55))
SKIRTING = Ramp((52, 51, 48), (72, 70, 66), (92, 89, 83))
JOIST = Ramp((16, 13, 10), (26, 21, 16), (38, 30, 22))
KITCHEN = Ramp((40, 42, 39), (54, 56, 52), (70, 72, 66), (88, 90, 82))
KITCHEN_TILE = Ramp((48, 52, 50), (62, 66, 63), (78, 82, 77))
CELLAR = Ramp((15, 15, 14), (21, 21, 20), (29, 29, 27), (39, 38, 35), (50, 48, 44))
FABRIC = Ramp((28, 30, 34), (38, 40, 46), (50, 53, 60), (64, 67, 74))        # sofa, curtains
WOOD_FURN = Ramp((20, 15, 12), (30, 22, 17), (42, 31, 23), (55, 41, 30))
PAPER = Ramp((110, 108, 98), (140, 138, 126), (166, 162, 148))
CANDLE = Ramp((120, 112, 92), (160, 150, 120), (196, 186, 150))
FLAME = Ramp((150, 96, 40), (214, 164, 86), (246, 226, 170))

# -------------------------------------------------------- countryside
# Chapter two: out of town. Green-greys, mud, wet tarmac, concrete, tin, and
# the moon's cold rim on the edges of things. Nothing here is lit warm except
# what's burning.
HEDGE = Ramp((12, 15, 12), (17, 22, 16), (24, 30, 22), (32, 39, 29), (42, 49, 37))
FIELD = Ramp((28, 30, 23), (38, 40, 30), (50, 51, 38), (62, 62, 46))
MUD = Ramp((17, 14, 11), (25, 20, 15), (35, 28, 21), (46, 38, 28))
DRYSTONE = Ramp((30, 31, 29), (42, 43, 40), (55, 55, 51), (69, 69, 64))
COUNTRY_SKY = Ramp((7, 8, 10), (10, 12, 15), (14, 16, 20), (19, 22, 27))
VERGE = Ramp((14, 17, 13), (20, 24, 17), (27, 32, 22), (36, 41, 29), (47, 51, 37))        # rough wet grass
STUBBLE = Ramp((26, 26, 20), (36, 35, 26), (48, 46, 34), (60, 57, 42))                     # a cut field
PLOUGH = Ramp((14, 12, 10), (21, 18, 14), (29, 25, 19), (38, 33, 25))                      # turned earth
BYPASS = Ramp((10, 11, 14), (14, 16, 20), (19, 22, 27), (26, 30, 36), (35, 40, 47))        # newer, smoother, wet
ROAD_WHITE = Ramp((70, 72, 70), (98, 100, 96), (122, 124, 118))                            # lines, faded
CONCRETE = Ramp((24, 25, 25), (34, 35, 34), (46, 47, 45), (60, 60, 57), (76, 75, 71))      # the bridge, the forecourt
CONCRETE_STAIN = Ramp((14, 15, 14), (21, 21, 20))
TIN = Ramp((19, 21, 23), (28, 31, 33), (40, 43, 45), (54, 57, 58), (70, 72, 72))           # corrugated, galvanised gone dull
HAY = Ramp((36, 32, 21), (52, 46, 30), (70, 62, 41), (88, 79, 53))
BALE_WRAP = Ramp((5, 6, 7), (10, 11, 13), (18, 20, 23), (32, 35, 40))                      # black silage wrap, with a sheen
RENDER = Ramp((38, 38, 35), (52, 51, 47), (66, 65, 59), (82, 80, 73))                      # whitewash gone grey
CREOSOTE = Ramp((13, 11, 9), (20, 17, 14), (28, 24, 19), (38, 32, 26))                     # barn boards
SIGN_GREEN = Ramp((13, 22, 19), (19, 31, 26), (27, 41, 35))                                # a primary route sign, muted
CANOPY = Ramp((44, 45, 45), (62, 63, 62), (82, 83, 80), (102, 102, 98))                    # the petrol canopy's fascia
HAZARD = Ramp((36, 34, 22), (52, 50, 31), (70, 68, 42))                                     # crash-guard bands, the yellow gone
SOOT = Ramp((7, 6, 6), (13, 11, 10), (21, 18, 16), (31, 26, 22))                           # the burnt-out car
SPRAY_WHITE = Ramp((84, 84, 80), (112, 112, 106))                                          # stencil paint
SPRAY_BLACK = Ramp((7, 7, 8), (15, 15, 16))
# The moon: the cold rim it puts on edges, the disc itself, the stars you can
# see now the town's behind you.
MOON_RIM = Ramp((38, 44, 56), (60, 68, 84), (90, 100, 120))
MOON = Ramp((118, 124, 134), (160, 166, 174), (200, 204, 208))
STAR = Ramp((40, 44, 56), (64, 70, 86), (96, 102, 118))
# Dawn (beats a and c): grey first light, no sun. A pale band low down.
DAWN_SKY = Ramp((26, 30, 40), (36, 41, 52), (48, 54, 66), (64, 70, 82), (84, 89, 99), (108, 111, 117))
FAR_NIGHT = Ramp((4, 5, 7), (7, 8, 11), (10, 12, 16), (14, 16, 21))                        # far hills, unshaded
# Dawn out in the open: the sky lighter all over and a wide pale band at the
# horizon (cold, no sun); the far hills hazed towards it, low contrast.
DAWN_OPEN = Ramp((44, 49, 60), (55, 61, 73), (68, 74, 86), (83, 89, 100), (99, 104, 113),
                 (116, 120, 126), (132, 135, 139), (146, 148, 150))
FAR_DAWN = Ramp((50, 55, 64), (58, 63, 72), (67, 72, 81), (77, 82, 90))
# The valley from the hill at night: moonlit fields, a shade up from the far hills.
VALLEY_NIGHT = Ramp((9, 11, 14), (13, 15, 19), (18, 21, 26), (24, 27, 33), (31, 35, 42))

# ------------------------------------------------------------- the line
STEEL = Ramp((15, 18, 22), (23, 28, 34), (33, 40, 47), (46, 55, 63), (64, 74, 83), (88, 98, 106))
FLOOD_WHITE = Ramp((140, 148, 154), (184, 192, 196), (222, 228, 230))
CHAINLINK = Ramp((36, 41, 46), (58, 65, 72), (84, 92, 98))
BARRIER = Ramp((44, 46, 46), (60, 62, 60), (78, 80, 76), (96, 97, 92))
FATIGUES = Ramp((21, 24, 24), (30, 34, 33), (40, 45, 43), (52, 57, 54))
ARMBAND = RED
# The line's vehicles: flat olive drab gone grey with dust, matt, unlit.
LINE_PAINT = Ramp((20, 23, 20), (28, 32, 28), (38, 43, 37), (50, 56, 48), (64, 70, 60))
LENS = Ramp((90, 94, 92), (150, 152, 144), (214, 212, 196))

# ---------------------------------------------------- the crossroads' camps
RUST = Ramp((30, 18, 13), (45, 27, 18), (62, 37, 25), (80, 51, 34), (96, 64, 43))
SCRAP_WOOD = Ramp((22, 18, 15), (32, 27, 21), (44, 36, 28), (57, 47, 36))
FIRELIGHT = Ramp((66, 32, 14), (112, 58, 24), (160, 94, 42), (204, 142, 76))
TARP = Ramp((20, 25, 24), (29, 35, 33), (40, 47, 43))

# ------------------------------------------------------------------ people
# 3 tones each, dark -> light. Humans and zombies share one body base
# (tools/art/humans.py); only these change.
SKIN = [
    [(92, 68, 56), (126, 96, 78), (152, 120, 98)],
    [(62, 43, 34), (86, 61, 47), (110, 80, 62)],
    [(112, 90, 76), (146, 120, 100), (172, 146, 124)],
]
ZOMBIE_SKIN = [
    [(58, 62, 56), (80, 84, 74), (100, 102, 90)],        # grey-green, the blood gone out of it
    [(70, 66, 62), (92, 88, 80), (112, 106, 96)],
]
HAIR = {
    "player": [(24, 18, 15), (38, 28, 22), (56, 42, 33)],
    "dark": [(14, 13, 13), (24, 22, 21), (36, 33, 31)],
    "grey": [(52, 52, 50), (74, 73, 70), (96, 94, 90)],
    "zombie": [(20, 19, 17), (32, 30, 27), (44, 41, 37)],
}
HOODIE = [(17, 20, 23), (25, 30, 34), (36, 42, 47), (50, 57, 62)]        # the player: charcoal hoodie
JEANS = [(17, 21, 28), (26, 31, 40), (38, 45, 55)]
TRAINERS = [(24, 24, 26), (60, 60, 60), (100, 98, 94)]
# Jamie (9): a mustard hoodie three sizes too big, grey joggers, scuffed white
# trainers. Muted, but the warmest thing on a dark street, so you can find him.
# Muted mustard: an old hoodie of yours, washed too many times. Under the
# floodlights it mustn't turn into a yellow blob.
JAMIE_HOODIE = [(38, 32, 21), (59, 49, 32), (81, 68, 44), (104, 88, 58)]
JOGGERS = [(26, 26, 28), (38, 38, 41), (52, 52, 55)]
KID_TRAINERS = [(30, 30, 32), (74, 74, 74), (118, 116, 110)]
SHIRT_TORN = [(36, 38, 36), (50, 52, 48), (66, 68, 62), (80, 82, 75)]   # a zombie's work shirt
TROUSERS_TORN = [(22, 22, 24), (32, 32, 34), (44, 44, 46)]
SHOE_OLD = [(14, 13, 12), (26, 24, 22), (40, 37, 34)]
PIPE = [(34, 36, 38), (60, 63, 64), (96, 98, 96)]
# Chapter two's dead. A road worker's hi-vis jacket, the yellow gone out of it
# (it reads as the palest coat on the road), reflective tape grey-white. A
# farmer's waxed jacket, olive gone to brown, a cord collar, and wellies.
HIVIS = [(58, 60, 36), (82, 84, 50), (106, 108, 66), (128, 130, 84)]
HIVIS_TAPE = (150, 150, 142)
WAX = [(24, 25, 19), (35, 37, 28), (48, 50, 38), (62, 64, 49)]
WAX_COLLAR = (58, 46, 32)
WELLIES = [(14, 18, 15), (24, 30, 25), (38, 44, 37)]
# The crossroads (only a body in chapter two): a dark work coat, the hood up.
RAIDER_COAT = [(25, 22, 18), (36, 32, 26), (49, 44, 35), (63, 57, 45)]
# The line: soldiers in fatigues and helmets, a red armband (the line's only
# colour). Marsh: a long dark greatcoat, black gloves, a peaked cap with a red
# band, older paler skin. Guns are near-black gunmetal.
FATIGUE_TOP = [(27, 31, 28), (37, 42, 38), (49, 55, 50), (63, 69, 62)]
FATIGUE_LEGS = [(23, 26, 24), (33, 37, 34), (45, 49, 45)]
HELMET = [(24, 27, 25), (37, 41, 37), (54, 58, 52)]
BOOTS = [(11, 11, 11), (21, 21, 21), (35, 34, 33)]
MARSH_SKIN = [(112, 100, 94), (148, 136, 128), (178, 168, 160)]
MARSH_COAT = [(17, 18, 19), (26, 27, 29), (37, 38, 40), (51, 52, 54)]
MARSH_TROUSERS = [(15, 16, 17), (23, 24, 26), (33, 34, 36)]
CAP = [(14, 15, 16), (25, 26, 28), (39, 40, 42)]
GLOVES = [(10, 10, 10), (18, 18, 18), (30, 30, 30)]
GUNMETAL = [(12, 13, 14), (24, 26, 28), (42, 45, 48)]
