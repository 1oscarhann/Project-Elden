"""The house cross-section (This War of Mine style): No. 14 cut open, front
wall removed, every floor visible at once. Cellar, ground floor, first floor,
loft. The neighbours either side are dark party walls fading to nothing.

Writes:
  interior/house14.png/_n.png/.tres   the painting (lit by the room lights)
  interior/house14.json               the LAYOUT: collision, one-way platforms,
                                      light blockers, stairs, ladder, doors,
                                      hiding spots, the safe spot, lights,
                                      pickups. The game builds the house from
                                      this (scenes/world/house_section.gd), so
                                      the collision can never drift from the art.

House-local coordinates: x = 0 at the outside of the left wall, y = 0 on the
ground floor's floor; up is negative. The painting's top-left sits at
CANVAS_OFFSET.
"""
import json
import os
import random

from .core import Canvas, fbm, bayer, clamp, bevel_box, mix, save, ART
from . import palette as P
from .street import _bricks

W = 224                       # outside wall to outside wall
CANVAS_OFFSET = (-120, -232)
CW, CH = W + 240, 328         # canvas size

GF, FF = 0, -80               # floor surfaces
FF_CEIL = -152
CELLAR = 72
EAVES = -160
APEX = (112, -218)

# The layout (house-local). Everything below is also drawn from these numbers.
SOLIDS = [
    [0, EAVES, 8, 248],                  # left outer wall
    [216, EAVES, 8, 248],                # right outer wall
    [8, 0, 164, 8],                      # ground floor slab (left of the hatch)
    [188, 0, 28, 8],                     # ground floor slab (right of the hatch)
    [72, FF, 144, 8],                    # first floor slab (right of the stairwell)
    [8, FF_CEIL - 8, 208, 8],            # first floor ceiling
    [-40, CELLAR, 304, 16],              # cellar floor
]
PLATFORMS = [[8, FF, 64, 4], [172, 0, 16, 4]]          # over the stairwell, over the hatch
# Partition lintels: light goes through the doorways, not over the walls.
OCCLUDERS = [[99, -72, 3, 22], [159, -72, 3, 22], [71, FF - 72, 3, 22], [151, FF - 72, 3, 22]]
STAIRS = {"bottom": [16, 0], "top": [72, FF]}
LADDER = {"bottom": [180, CELLAR], "top": [180, 0]}
DOORS = {"front": [87, 0], "back": [203, 0]}
HIDE = [{"kind": "under_stairs", "pos": [56, 0]}, {"kind": "cupboard", "pos": [143, FF]}]
SAFE = [91, FF]
LIGHTS = [
    {"kind": "tv", "pos": [151, -28]},
    {"kind": "candle", "pos": [91, FF - 19]},
    {"kind": "moon", "pos": [178, -46]},
    {"kind": "street_spill", "pos": [87, -58]},
    {"kind": "grate", "pos": [70, 16]},
]
PICKUPS = [{"kind": "bottle", "pos": [38, CELLAR]}, {"kind": "brick", "pos": [128, CELLAR]}]
ROOMS = [
    {"name": "hall", "rect": [8, -72, 92, 72]}, {"name": "living room", "rect": [100, -72, 60, 72]},
    {"name": "kitchen", "rect": [160, -72, 56, 72]}, {"name": "landing", "rect": [8, FF - 72, 64, 72]},
    {"name": "jamie's room", "rect": [72, FF - 72, 80, 72]}, {"name": "bathroom", "rect": [152, FF - 72, 64, 72]},
    {"name": "cellar", "rect": [8, 8, 208, 64]},
]


class Section:
    """A canvas addressed in house-local coordinates. Other cross-sections
    (the petrol station, the farm) pass their own offset and size."""

    def __init__(self, offset=CANVAS_OFFSET, size=(CW, CH)):
        self.cv = Canvas(size[0], size[1])
        self.ox, self.oy = -offset[0], -offset[1]

    def px(self, x, y, col, h=None):
        self.cv.px(x + self.ox, y + self.oy, col, h)

    def rect(self, x, y, w, h, col, height=None):
        self.cv.rect(x + self.ox, y + self.oy, w, h, col, height)

    def box(self, x, y, w, h, ramp, seed=1, base=0.5, edge=0.18, height=0.8, noise=0.18):
        bevel_box(self.cv, x + self.ox, y + self.oy, w, h, ramp, seed=seed, base=base, noise=noise,
                  edge=edge, height=height)

    def darken(self, x, y, f):
        self.cv.darken(x + self.ox, y + self.oy, f)

    def get(self, x, y):
        return self.cv.get(x + self.ox, y + self.oy)


# ---------------------------------------------------------------- surfaces
def wallpaper(s, x0, y0, w, h, ramp, seed, motif=True):
    n = fbm(seed, 64)
    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w):
            v = 0.45 + (n(x, y) - 0.5) * 0.18
            if motif and (x % 12, y % 14) in ((5, 4), (6, 5), (4, 5), (5, 6), (11, 11), (0, 12)):
                v += 0.22                                  # a tired little floral repeat
            if motif and x % 12 == 0:
                v -= 0.05                                  # paper seams
            v -= clamp((y - (y0 + h - 14)) / 14.0) * 0.15  # scuffed low down
            s.px(x, y, ramp.at(v, x, y), 0.35)
    for x in range(x0, x0 + w):                            # skirting board, cornice
        for t in range(4):
            s.px(x, y0 + h - 1 - t, P.SKIRTING.at(0.3 + t * 0.15, x, t), 0.75)
        s.px(x, y0, P.PLASTER[3], 0.6)
        s.px(x, y0 + 1, P.PLASTER[2], 0.5)


def floorboards(s, x0, y, w, depth, seed):
    """A floor in section: boards on top, then joists cut end on."""
    n = fbm(seed, 32)
    for x in range(x0, x0 + w):
        for t in range(2):
            v = 0.6 - t * 0.2 + (n(x, y) - 0.5) * 0.2 - (0.2 if x % 19 == 0 else 0)
            s.px(x, y + t, P.FLOORBOARD.at(v, x, t), 0.9)
        for t in range(2, depth):
            joist = (x % 16) < 3
            col = P.JOIST.at(0.55 - t * 0.05, x, t) if joist else P.PLASTER.at(0.15, x, t)
            if t == depth - 1:
                col = P.PLASTER[1]                          # the ceiling underneath
            s.px(x, y + t, col, 0.85 if joist else 0.4)


def cut_wall(s, x0, y0, w, h, seed):
    _bricks(s.cv, x0 + s.ox, y0 + s.oy, w, h, seed, ramp=P.BRICK_DARK, damp=False)
    for y in range(y0, y0 + h):
        s.px(x0, y, P.BRICK[1], 0.95)                      # the cut edge catches light
        s.px(x0 + w - 1, y, P.BRICK[1], 0.95)


def partition(s, x, y_floor, seed):
    """An internal wall with an open doorway: the lintel, the frame."""
    top = y_floor - 72
    for y in range(top, y_floor - 52):
        for xx in range(x - 1, x + 2):
            s.px(xx, y, P.PLASTER.at(0.35 + (0.2 if xx == x + 1 else 0), xx, y), 0.8)
    for y in range(y_floor - 52, y_floor):
        s.px(x - 2, y, P.SKIRTING[1], 0.85)               # architrave
        s.px(x + 2, y, P.SKIRTING[0], 0.7)
    s.rect(x - 3, y_floor - 53, 7, 1, P.SKIRTING[2], 0.9)


# ----------------------------------------------------------------- rooms
def ground_floor(s):
    wallpaper(s, 8, -72, 92, 72, P.WALLPAPER, 801)                 # hall
    wallpaper(s, 100, -72, 60, 72, P.WALLPAPER, 802)               # living room
    for y in range(-72, 0):                                        # kitchen: tiles + paint
        for x in range(160, 216):
            if -40 <= y < -22:
                v = 0.5 + (0.2 if (x % 6 == 0 or y % 6 == 0) else 0) * -1
                s.px(x, y, P.KITCHEN_TILE.at(v, x, y), 0.6 if (x % 6 and y % 6) else 0.3)
            else:
                s.px(x, y, P.PLASTER.at(0.4 + bayer(x, y) * 0.1, x, y), 0.4)
    # Front door (the inside of it), in the hall.
    s.rect(77, -54, 21, 54, P.SKIRTING[1], 0.85)
    s.box(79, -52, 17, 52, P.DOOR_PAINT[2], seed=811, base=0.45, edge=0.12)
    s.rect(82, -48, 11, 10, P.WINDOW_DARK[2], 0.3)                 # its glass (street glow)
    s.rect(84, -27, 7, 2, P.CHROME[1], 0.95)                       # letterbox
    s.rect(80, -2, 15, 2, P.CARPET[3], 0.6)                        # doormat
    for i, (hx, hy) in enumerate(((60, -44), (66, -40))):          # coats on hooks
        s.box(hx, hy, 7, 18, P.FABRIC, seed=812 + i, base=0.35 + i * 0.1, edge=0.1, height=0.6)
    # Stairs: stringer, treads, carpet runner. Under them: the cupboard.
    bx, by = STAIRS["bottom"]
    tx, ty = STAIRS["top"]
    steps = 10
    for i in range(steps):
        x = bx + (tx - bx) * i / steps
        y = by + (ty - by) * (i + 1) / steps
        s.rect(int(x), int(y), int((tx - bx) / steps) + 2, 2, P.FLOORBOARD[3], 0.9)
        s.rect(int(x), int(y) + 2, int((tx - bx) / steps) + 2, int((by - ty) / steps) - 2, P.CARPET[2], 0.7)
    for x in range(bx, tx + 1):                                    # stringer + the triangle under it
        yy = by + (ty - by) * (x - bx) / (tx - bx)
        for y in range(int(yy) + 8, 0):
            s.px(x, y, P.PLASTER.at(0.28 + bayer(x, y) * 0.08, x, y), 0.5)
        for t in range(3):
            s.px(x, int(yy) + 8 + t, P.SKIRTING[1], 0.85)
    s.box(48, -36, 16, 36, P.WOOD_FURN, seed=813, base=0.4, edge=0.15)   # under-stairs door
    s.px(61, -18, P.CHROME[2], 1.0)
    # Handrail up the stairs.
    for x in range(bx, tx):
        yy = by + (ty - by) * (x - bx) / (tx - bx)
        s.px(x, int(yy) - 18, P.WOOD_FURN[3], 0.95)
        if (x - bx) % 7 == 0:
            for y in range(int(yy) - 17, int(yy) - 1):
                s.px(x, y, P.WOOD_FURN[2], 0.85)
    # Living room: chimney breast + fireplace, sofa, the TV.
    s.box(114, -72, 32, 72, P.PLASTER, seed=821, base=0.4, edge=0.08, height=0.7)
    s.rect(118, -26, 24, 26, (8, 7, 6), 0.0)                       # the hearth, black
    s.rect(116, -28, 28, 3, P.WOOD_FURN[3], 0.95)                  # mantel
    for i, c in enumerate(((60, 66, 60), (70, 62, 54), (54, 56, 62))):
        s.rect(120 + i * 7, -36, 4, 8, c, 0.7)                     # photo frames
    s.rect(129, -35, 2, 6, P.PAPER[0], 0.8)
    s.box(102, -18, 26, 18, P.FABRIC, seed=822, base=0.42, edge=0.15, height=0.75)   # sofa
    s.box(102, -26, 6, 26, P.FABRIC, seed=823, base=0.35, edge=0.12, height=0.8)
    s.rect(110, -20, 10, 3, P.FABRIC[3], 0.8)                      # a blanket left on it
    s.box(146, -14, 12, 14, P.WOOD_FURN, seed=824, base=0.4, edge=0.15)             # TV stand
    s.rect(148, -34, 8, 20, P.TYRE[1], 0.6)                        # the TV, side on
    s.rect(147, -33, 2, 18, P.WINDOW_TV[1], 0.4)                   # its screen edge
    s.rect(150, -16, 4, 2, P.TYRE[0], 0.5)
    # Kitchen: units, sink, window, back door, the hatch in the floor.
    s.box(162, -22, 30, 22, P.KITCHEN, seed=831, base=0.45, edge=0.15)
    s.rect(161, -23, 32, 2, P.CHROME[1], 0.95)                     # worktop
    s.rect(174, -24, 10, 2, P.CHROME[2], 0.95)                     # sink lip
    for x in (167, 178):
        s.rect(x, -18, 8, 1, P.KITCHEN[0], 0.4)
        s.px(x + 3, -16, P.CHROME[2], 1.0)
    s.box(162, -68, 30, 16, P.KITCHEN, seed=832, base=0.5, edge=0.12)               # wall cupboards
    s.rect(168, -50, 20, 22, P.UPVC[1], 0.8)                       # window over the sink
    s.rect(170, -48, 16, 18, P.WINDOW_DARK[1], 0.25)
    s.rect(177, -48, 2, 18, P.UPVC[0], 0.7)
    s.rect(193, -56, 19, 56, P.SKIRTING[1], 0.85)                  # back door
    s.box(195, -54, 15, 54, P.DOOR_PAINT[0], seed=833, base=0.45, edge=0.12)
    s.rect(198, -50, 9, 14, P.WINDOW_DARK[2], 0.3)
    s.px(207, -28, P.CHROME[2], 1.0)
    s.rect(196, -3, 10, 3, P.FLOORBOARD[1], 0.5)                   # a bowl, a bag of rubbish
    s.box(187, -10, 6, 10, P.FABRIC, seed=834, base=0.25, edge=0.1)
    s.rect(172, -1, 16, 1, P.JOIST[0], 0.2)                        # the hatch's edges (open)


def first_floor(s):
    y0 = FF - 72
    wallpaper(s, 8, y0, 64, 72, P.WALLPAPER, 841)                  # landing
    wallpaper(s, 72, y0, 80, 72, P.WALLPAPER_COLD, 842)            # jamie's room
    for y in range(y0, FF):                                        # bathroom: tiles halfway
        for x in range(152, 216):
            if y > FF - 34:
                v = 0.55 - (0.25 if (x % 8 == 0 or y % 8 == 0) else 0)
                s.px(x, y, P.KITCHEN_TILE.at(v, x, y), 0.6 if (x % 8 and y % 8) else 0.3)
            else:
                s.px(x, y, P.PLASTER.at(0.45 + bayer(x, y) * 0.08, x, y), 0.4)
    # Banister over the stairwell.
    for x in range(8, 72):
        s.px(x, FF - 18, P.WOOD_FURN[3], 0.95)
        s.px(x, FF - 17, P.WOOD_FURN[1], 0.8)
        if x % 6 == 0:
            for y in range(FF - 16, FF):
                s.px(x, y, P.WOOD_FURN[2], 0.85)
    s.box(68, FF - 22, 4, 22, P.WOOD_FURN, seed=843, base=0.5)     # newel post
    s.rect(30, y0 + 14, 14, 18, P.WOOD_FURN[1], 0.6)                # a picture frame
    s.rect(32, y0 + 16, 10, 14, P.PAPER[0], 0.5)
    s.rect(34, y0 + 22, 6, 6, (52, 58, 56), 0.5)
    # Jamie's room: a small bed, a bedside table with the candle, a poster,
    # a window with dinosaur curtains (faded), the wardrobe.
    s.box(98, FF - 12, 36, 12, P.WOOD_FURN, seed=851, base=0.35, edge=0.15)
    s.box(99, FF - 16, 34, 5, P.FABRIC, seed=852, base=0.55, edge=0.1, height=0.6)    # duvet
    for x in range(102, 130, 6):
        s.rect(x, FF - 15, 3, 2, (58, 66, 58), 0.6)                # little dinosaurs, faded
    s.box(126, FF - 20, 8, 6, P.PAPER, seed=853, base=0.3, edge=0.1, height=0.5)       # pillow
    s.box(84, FF - 14, 14, 14, P.WOOD_FURN, seed=854, base=0.45, edge=0.15)            # bedside table
    s.rect(77, y0 + 16, 14, 20, P.PAPER[0], 0.5)                   # poster
    s.rect(80, y0 + 22, 8, 8, (50, 58, 52), 0.5)
    s.rect(104, y0 + 14, 26, 30, P.UPVC[1], 0.8)                   # window
    s.rect(106, y0 + 16, 22, 26, P.WINDOW_DARK[1], 0.25)
    for y in range(y0 + 12, y0 + 46):
        for x in list(range(100, 107)) + list(range(127, 134)):
            s.px(x, y, mix(P.FABRIC.at(0.3 + (0.15 if x % 3 == 0 else 0), x, y), (50, 62, 52), 0.25), 0.55)
    s.box(136, FF - 54, 15, 54, P.WOOD_FURN, seed=855, base=0.42, edge=0.15)          # wardrobe
    s.rect(143, FF - 52, 1, 50, P.WOOD_FURN[0], 0.3)
    s.px(141, FF - 28, P.CHROME[2], 1.0)
    s.px(145, FF - 28, P.CHROME[2], 1.0)
    s.rect(110, FF - 3, 8, 3, P.FABRIC[1], 0.6)                    # a toy on the floor
    # Bathroom: toilet, basin, bath, small frosted window.
    s.box(156, FF - 14, 10, 14, P.UPVC, seed=861, base=0.55, edge=0.12)
    s.box(156, FF - 26, 4, 12, P.UPVC, seed=862, base=0.6, edge=0.1)
    s.box(170, FF - 30, 10, 6, P.UPVC, seed=863, base=0.6, edge=0.1)
    s.rect(174, FF - 24, 2, 24, P.UPVC[1], 0.7)
    s.box(184, FF - 16, 30, 16, P.UPVC, seed=864, base=0.55, edge=0.12)
    s.rect(186, y0 + 10, 18, 22, P.UPVC[1], 0.8)
    for y in range(y0 + 12, y0 + 30):
        for x in range(188, 202):
            s.px(x, y, P.WINDOW_DARK.at(0.5 + bayer(x, y) * 0.4, x, y), 0.3)


def cellar(s):
    n = fbm(871, 64)
    for y in range(8, CELLAR):
        for x in range(8, 216):
            v = 0.4 + (n(x, y) - 0.5) * 0.3 + (0.05 if (y // 6 + x // 14) % 2 else 0)
            v -= clamp((y - 52) / 20.0) * 0.2                     # damp at the foot
            s.px(x, y, P.CELLAR.at(v, x, y), 0.55 if (y % 6 and (x + (y // 6) * 7) % 14) else 0.2)
    for x in range(8, 216):
        s.px(x, CELLAR - 1, P.CELLAR[4], 0.8)
    # Shelves with jars and tins, an old armchair, coal, bricks.
    for sy in (CELLAR - 20, CELLAR - 38):
        s.rect(16, sy, 48, 2, P.WOOD_FURN[3], 0.9)
        rng = random.Random(sy)
        x = 18
        while x < 62:
            h = rng.randint(4, 8)
            col = rng.choice((P.KITCHEN[2], P.PAPER[0], P.WOOD_FURN[2], (44, 56, 46)))
            s.rect(x, sy - h, 3, h, col, 0.7)
            x += 4 + rng.randint(0, 2)
    s.box(80, CELLAR - 18, 22, 18, P.FABRIC, seed=872, base=0.3, edge=0.15, height=0.75)
    s.box(80, CELLAR - 26, 5, 26, P.FABRIC, seed=873, base=0.25, edge=0.1)
    for i in range(40):                                            # coal heap
        rng = random.Random(900 + i)
        x = 196 + rng.randint(-10, 14)
        y = CELLAR - 1 - int(rng.random() * (10 - abs(x - 200) * 0.5))
        if y < CELLAR:
            s.rect(x, y, 2, 2, P.TYRE[rng.randint(0, 2)], 0.7)
    for i in range(6):                                             # a pile of bricks
        s.box(118 + (i % 3) * 7 + (i // 3) * 3, CELLAR - 4 - (i // 3) * 4, 7, 4, P.BRICK, seed=880 + i,
              base=0.5, edge=0.2, height=0.8)
    # The grate up to the street: a little light gets in here.
    s.rect(62, 10, 18, 8, (6, 6, 7), 0.0)
    for x in range(62, 80, 3):
        s.rect(x, 10, 1, 8, P.LAMP_METAL[3], 0.9)
    # Ladder up to the kitchen hatch.
    lx = LADDER["bottom"][0]
    for y in range(0, CELLAR):
        s.px(lx - 5, y, P.WOOD_FURN[2], 0.9)
        s.px(lx + 4, y, P.WOOD_FURN[3], 0.9)
        if y % 8 == 4:
            s.rect(lx - 4, y, 8, 1, P.WOOD_FURN[3], 0.95)


def loft(s):
    """The roof in section: slates on rafters, a water tank, boxes."""
    ax, ay = APEX
    for x in range(-4, W + 4):
        k = abs(x - ax) / (ax + 4)
        top = int(ay + (EAVES - ay) * k)
        for y in range(top, EAVES):
            depth = y - top
            if depth < 3:
                s.px(x, y, P.SLATE.at(0.5 - depth * 0.15, x, y), 0.9)        # slates
            elif depth < 6:
                s.px(x, y, P.JOIST.at(0.5, x, y), 0.8)                       # rafter
            else:
                s.px(x, y, P.JOIST.at(0.1 + bayer(x, y) * 0.08, x, y), 0.3)  # the dark loft
    for x in range(20, 204, 24):                                   # truss posts
        k = abs(x - ax) / (ax + 4)
        top = int(ay + (EAVES - ay) * k) + 4
        for y in range(top, EAVES):
            s.px(x, y, P.JOIST[1], 0.7)
    s.box(90, EAVES - 22, 24, 22, P.LAMP_METAL, seed=891, base=0.3, edge=0.12)  # water tank
    s.box(140, EAVES - 12, 16, 12, P.FENCE_WOOD, seed=892, base=0.35)          # boxes
    s.box(150, EAVES - 20, 12, 8, P.FENCE_WOOD, seed=893, base=0.4)
    floorboards(s, 8, EAVES, 208, 8, 894)


def neighbours(s):
    """The terrace carries on either side: the next houses are dark."""
    n = fbm(901, 64)
    for x in range(CANVAS_OFFSET[0], CANVAS_OFFSET[0] + CW):
        if 0 <= x < W:
            continue
        d = -x if x < 0 else x - (W - 1)
        fade = clamp(1.0 - d / 110.0)
        if fade <= 0:
            continue
        # Their roof line.
        for y in range(EAVES - 4, EAVES + 2):
            if bayer(x, y) < fade - 0.5:
                s.px(x, y, P.SLATE[1], 0.6)
        # Their rooms: near-black with the floors showing as faint lines.
        for y in range(EAVES + 2, CELLAR + 16):
            v = 0.15 + (n(x, y) - 0.5) * 0.1
            col = P.BRICK_DARK.at(v * fade, x, y)
            if y in (FF, FF + 1, GF, GF + 1, FF_CEIL - 8):
                col = P.JOIST.at(0.4 * fade, x, y)
            if bayer(x, y) < fade * 1.4 - 0.6:
                s.px(x, y, col, 0.3)
    # The ground beside the cellar.
    for x in range(CANVAS_OFFSET[0], CANVAS_OFFSET[0] + CW):
        for y in range(8, CH + CANVAS_OFFSET[1]):
            if 0 <= x < W and y < CELLAR + 16:
                continue
            if s.get(x, y) is None or y >= CELLAR + 16:
                s.px(x, y, P.SOIL.at(0.2 + (n(x, y) - 0.5) * 0.3, x, y), 0.4)


def build():
    s = Section()
    neighbours(s)
    loft(s)
    ground_floor(s)
    first_floor(s)
    cellar(s)
    # The cut: outer walls, floors.
    cut_wall(s, 0, EAVES, 8, CELLAR + 16 - EAVES, 911)
    cut_wall(s, 216, EAVES, 8, CELLAR + 16 - EAVES, 912)
    floorboards(s, 8, GF, 208, 8, 913)
    floorboards(s, 8, FF, 208, 8, 914)
    floorboards(s, 8, FF_CEIL - 8, 208, 8, 915)
    for x in range(8, 72):                                             # the stairwell: no joists here
        for y in range(FF + 2, FF + 8):
            s.cv.c[y + s.oy][x + s.ox] = None
    for x in range(172, 188):                                          # the hatch: an opening
        for y in range(GF, GF + 8):
            s.px(x, y, (5, 5, 6), 0.0)
    for x in range(-40, W + 40):                                       # cellar floor slab
        for y in range(CELLAR, CELLAR + 16):
            s.px(x, y, P.CELLAR.at(0.3 - (y - CELLAR) * 0.02 + bayer(x, y) * 0.1, x, y), 0.6 if y > CELLAR else 0.9)
    partition(s, 100, GF, 921)
    partition(s, 160, GF, 922)
    partition(s, 72, FF, 923)
    partition(s, 152, FF, 924)
    save(s.cv, "interior/house14")
    layout = {
        "canvas_offset": list(CANVAS_OFFSET), "size": [W, CELLAR + 16 - APEX[1]],
        "solids": SOLIDS, "platforms": PLATFORMS, "occluders": OCCLUDERS,
        "stairs": [STAIRS], "ladders": [LADDER], "doors": DOORS, "hide": HIDE, "safe_spot": SAFE,
        "lights": LIGHTS, "pickups": PICKUPS, "rooms": ROOMS,
        "floors": {"cellar": CELLAR, "ground": GF, "first": FF},
    }
    with open(os.path.join(ART, "interior", "house14.json"), "w") as f:
        json.dump(layout, f, indent=1)
    print("wrote art/interior/house14.json")
