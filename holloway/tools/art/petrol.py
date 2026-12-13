"""The petrol station at the edge of town (chapter two, beat c): where you
sleep through the day.

Street lane (the floor y 0; the shop front stands on it like a terrace):
  petrol/shop        256x150 the shop front: glass, a shutter half down, the door, the gas cage
  petrol/canopy      288x112 the canopy: its fascia, dead light panels, two columns
  petrol/pumps       72x60   an island, two pumps, a nozzle left on the ground
  petrol/totem       44x128  the price sign, half its numbers fallen out
  petrol/forecourt   256x96  concrete slabs, oil, a drain (in place of street/ground)
Back lane (the field behind it):
  petrol/rear        256x124 the back wall: blank brick, a barred office window, a
                     drainpipe, the store's steel back door (x 200..222), a big bin
Inside lane (a cross-section, like No. 14):
  interior/petrol    the shop cut open: the counter, a shelf pulled over, dead fridges,
                     the back office (the safe spot: you sleep here), the store
  interior/petrol.json  its LAYOUT (scenes/world/house_section.gd builds it)

The brand's gone: the fascia and the sign are blank where the logo was
taken down (or never was). No names in the art.
"""
import json
import math
import os
import random

from .core import Canvas, Ramp, fbm, bayer, clamp, mix, bevel_box, save, ART
from . import palette as P
from .interior import Section
from .street import _bricks

ALU = Ramp((40, 42, 44), (60, 62, 63), (84, 86, 86), (110, 111, 108))   # aluminium shopfront frames
GLASS_IN = Ramp((5, 6, 8), (9, 11, 14), (15, 18, 22), (28, 33, 40))     # dark glass, a reflection


def _shutter(cv, x0, y0, w, h, n):
    """A roller shutter: horizontal slats, the bottom bar, a padlock."""
    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w):
            slat = (y - y0) % 4
            v = [0.55, 0.45, 0.3, 0.12][slat] + (n(x * 2, y) - 0.5) * 0.12
            cv.px(x, y, P.TIN.at(v, x, y), 0.9 - slat * 0.12)
    for x in range(x0, x0 + w):
        cv.px(x, y0 + h, P.TIN[4], 0.95)
        cv.px(x, y0 + h + 1, P.TIN[1], 0.8)
    cv.rect(x0 + w // 2 - 1, y0 + h + 2, 3, 4, P.LAMP_METAL[3], 0.95)


def shop():
    """The shop front. Glass from the plinth to the fascia in aluminium
    frames; a shutter pulled half down over the left; the door; brick on the
    right with the gas-bottle cage and a dead ice chest."""
    W, H = 256, 150
    cv = Canvas(W, H)
    n = fbm(701, 128)
    rng = random.Random(702)
    # The fascia: a flat band, a dark stripe, the blank sign box.
    for y in range(0, 20):
        for x in range(W):
            v = 0.55 + (n(x, y * 3) - 0.5) * 0.1 - (0.35 if 13 <= y <= 15 else 0)
            if y == 0:
                v += 0.25
            if y == 19:
                v -= 0.3
            cv.px(x, y, P.CANOPY.at(v, x, y), 0.9)
    cv.rect(60, 3, 96, 9, P.CANOPY[0], 0.6)                      # where the sign was: screw holes, grime
    for x in (62, 153):
        cv.px(x, 5, P.LAMP_METAL[3], 0.95)
        cv.px(x, 10, P.LAMP_METAL[3], 0.95)
    # The glass front, dark inside: shelving shapes, a lit-up nothing.
    for y in range(20, 122):
        for x in range(4, 200):
            v = 0.3 + (0.35 if (x - y * 0.8) % 61 < 6 else 0) + bayer(x, y) * 0.15
            col = GLASS_IN.at(v, x, y)
            if 70 < y < 118 and (x // 30) % 2 == 0 and (y - 70) % 12 < 2:
                col = GLASS_IN[2]                                # shelves through the glass
            cv.px(x, y, col, 0.25)
    for x0 in (4, 52, 100, 148, 196):                            # mullions, transom
        for y in range(20, 122):
            for k in range(4):
                cv.px(x0 + k, y, ALU.at(0.3 + k * 0.15, x0, y), 0.9)
    for x in range(4, 200):
        cv.px(x, 20, ALU[3], 0.95)
        cv.px(x, 21, ALU[1], 0.8)
    for (px_, py_, w, h) in ((60, 64, 14, 18), (78, 70, 12, 14), (110, 60, 16, 22)):   # posters, faded
        bevel_box(cv, px_, py_, w, h, P.POSTER, seed=px_, base=0.5, edge=0.1, height=0.4)
        cv.rect(px_ + 2, py_ + 3, w - 4, 2, P.POSTER[0], 0.4)
    # The door: glass in a heavier frame, a push bar.
    for y in range(40, 122):
        for x in (152, 153, 180, 181):
            cv.px(x, y, ALU[2], 0.95)
    for x in range(152, 182):
        cv.px(x, 40, ALU[3], 0.95)
    cv.rect(156, 84, 22, 2, ALU[3], 0.95)
    cv.rect(160, 98, 14, 4, P.PAPER[0], 0.6)                     # a note taped to it (unreadable)
    # The shutter, half down over the left: somebody got it this far.
    _shutter(cv, 4, 22, 96, 54, n)
    # Brick on the right, the plinth along the bottom.
    _bricks(cv, 200, 20, 56, 130, 703)
    _bricks(cv, 0, 122, 200, 28, 704)
    for x in range(0, 200):
        cv.px(x, 122, P.CONCRETE[3], 0.95)
    # The gas cage: mesh, bottles inside.
    for y in range(96, 150):
        for x in range(206, 248):
            if (x + y) % 5 == 0 or (x - y) % 5 == 0 or x in (206, 247) or y == 96:
                cv.px(x, y, P.CHAINLINK.at(0.5, x, y), 0.8)
    for i, bx in enumerate((210, 222, 234)):
        for y in range(118 - (i % 2) * 2, 148):
            for x in range(bx, bx + 9):
                v = 0.5 - abs(x - bx - 3) * 0.06 + (0.2 if y < 121 else 0)
                cv.px(x, y, P.CAR_PAINT[4].at(v, x, y), 0.8)
    # Grime up from the ground.
    for y in range(H - 10, H):
        for x in range(W):
            if bayer(x, y) < (y - H + 10) * 0.07:
                cv.darken(x, y, 0.8)
    save(cv, "petrol/shop")


def canopy():
    """The canopy over the pumps: a deep fascia band (blank where the brand
    was), the underside with its light panels dead (one hanging by its
    wires), two columns with crash guards. Open between."""
    W, H = 288, 112
    cv = Canvas(W, H)
    n = fbm(711, 128)
    for y in range(0, 22):
        for x in range(W):
            v = 0.6 + (n(x, y * 3) - 0.5) * 0.1
            if y in (0, 1):
                v += 0.2
            if 15 <= y <= 17:
                v -= 0.4                                         # the stripe
            if y == 21:
                v -= 0.35
            cv.px(x, y, P.CANOPY.at(v, x, y), 0.9)
    cv.rect(104, 3, 80, 10, P.CANOPY[0], 0.55)                   # the empty logo box
    for y in range(22, 28):                                      # the underside
        for x in range(4, W - 4):
            v = 0.2 - (y - 22) * 0.03
            if (x - 20) % 44 < 22 and y < 26:
                v = 0.32                                         # light panels, dead
            cv.px(x, y, P.CANOPY.at(v, x, y), 0.5)
    for t in range(16):                                          # one hanging off its wires
        x = 154 + int(t * 0.8)
        y = 28 + int(t * 0.55)
        for k in range(3):
            cv.px(x, y + k, P.CANOPY.at(0.35 - k * 0.1, x, y), 0.7)
    for t in range(6):
        cv.px(152, 26 + t, P.TYRE[2], 0.6)
        cv.px(166, 26 + t + 4, P.TYRE[2], 0.6)
    for x0 in (36, W - 44):                                      # columns
        for y in range(28, H):
            for k in range(8):
                v = 0.6 - k * 0.06 + (n(x0 + k, y) - 0.5) * 0.1
                cv.px(x0 + k, y, P.CANOPY.at(v, x0 + k, y), 0.9)
        for y in range(H - 26, H):                               # the crash guard: banded
            for k in range(-2, 10):
                band = ((y - (H - 26)) // 5) % 2
                cv.px(x0 + k, y, (P.CONCRETE if band else P.HAZARD).at(0.5, x0 + k, y), 0.9)
    save(cv, "petrol/canopy")


def pumps():
    """The island: a kerb, two pumps (dead screens, the nozzles in their
    holsters but one), a hose on the ground."""
    W, H = 72, 60
    cv = Canvas(W, H)
    for y in range(H - 6, H):
        for x in range(W):
            band = (x // 6) % 2
            cv.px(x, y, (P.CONCRETE if band else P.HAZARD).at(0.55 if y == H - 6 else 0.35, x, y), 0.9)
    for i, x0 in enumerate((8, 44)):
        bevel_box(cv, x0, 14, 20, 40, P.CANOPY, seed=720 + i, base=0.5, edge=0.18, height=0.85)
        cv.rect(x0 + 3, 18, 14, 8, GLASS_IN[1], 0.3)             # the screen, dead
        cv.rect(x0 + 3, 18, 14, 1, GLASS_IN[3], 0.5)
        cv.rect(x0 + 4, 30, 12, 3, P.CANOPY[0], 0.5)             # the price window
        cv.rect(x0, 10, 20, 4, P.CANOPY[3], 0.95)                # the cap
        cv.rect(x0 + 21, 30, 3, 6, P.TYRE[1], 0.7)               # a holster
        if i == 0:
            cv.rect(x0 + 20, 28, 4, 3, P.LAMP_METAL[3], 0.95)    # a nozzle in it
        for t in range(14):                                      # the hose loop
            x = x0 + 22 + int(3 * math.sin(t * 0.3))
            cv.px(x, 34 + t, P.TYRE[0], 0.6)
    for t in range(18):                                          # the other nozzle, dropped
        cv.px(64 - t // 3, 52 - (t % 3 == 0), P.TYRE[0], 0.6)
    cv.rect(52, 52, 5, 2, P.LAMP_METAL[3], 0.95)
    save(cv, "petrol/pumps")


def totem():
    """The price sign: a pole, the logo panel blank and cracked, four price
    rows with their digit tiles mostly fallen out."""
    W, H = 44, 128
    cv = Canvas(W, H)
    rng = random.Random(731)
    for y in range(60, H):
        for x in range(18, 26):
            cv.px(x, y, P.CANOPY.at(0.55 - (x - 18) * 0.05, x, y), 0.9)
    bevel_box(cv, 2, 0, 40, 64, P.CANOPY, seed=732, base=0.4, edge=0.15, height=0.85)
    cv.rect(5, 3, 34, 20, P.CANOPY[1], 0.6)                      # the logo panel, blank
    for t in range(12):                                          # a crack across it
        cv.px(10 + t * 2, 6 + t + (t % 3), P.CANOPY[0], 0.5)
    for r in range(4):
        y = 27 + r * 9
        cv.rect(5, y, 34, 7, GLASS_IN[0], 0.3)
        for k in range(4):
            if rng.random() < 0.4:
                d = str(rng.choice((1, 4, 7, 9)))
                from .street import _digits
                _digits(cv, 18 + k * 5, y + 1, d)
    save(cv, "petrol/totem")


def forecourt():
    """The forecourt: concrete slabs with expansion joints, a few oil stains
    where cars stood at the pumps, a drain, a faded bay line, then the kerb
    down to the road. 256 wide so the stains don't march in step."""
    W, H = 256, 96
    cv = Canvas(W, H)
    n = fbm(741, 256)
    n2 = fbm(743, 128)
    rng = random.Random(742)
    for y in range(H):
        for x in range(W):
            d = y / H
            if y < 72:
                v = 0.5 - d * 0.3 + (n(x * 2, y * 2) - 0.5) * 0.2
                col, h = P.CONCRETE.at(v, x, y), 0.75
                if x % 64 == 0 or y in (13, 40):
                    col, h = P.CONCRETE.at(0.1, x, y), 0.3
                stain = n(x + 31, y * 3) * 0.75 + n2(x * 2, y * 5 + 5) * 0.25
                if stain > 0.66 and bayer(x, y) < (stain - 0.66) * 7 - 0.35:   # oil: dark, a cold sheen
                    col, h = (P.CONCRETE_STAIN[0] if bayer(x, y) > -0.4 else (30, 34, 42)), 0.6
                if y == 0:
                    col, h = P.CONCRETE.at(0.8, x, y), 0.95
                if 26 <= y <= 27 and x % 128 < 70:
                    col = P.ROAD_WHITE.at(0.15, x, y)            # a bay line
            elif y < 78:
                col, h = P.KERB.at(0.6 if y == 72 else 0.3, x, y), 0.8
            else:
                col, h = P.BYPASS.at(0.25 - (y - 78) * 0.012, x, y), 0.4
            cv.px(x, y, col, h)
    cv.rect(154, 46, 12, 5, P.LAMP_METAL[0], 0.1)                # the drain
    for x in range(154, 166, 2):
        cv.rect(x, 46, 1, 5, P.LAMP_METAL[2], 0.9)
    for _ in range(20):
        cv.px(rng.randrange(W), rng.randrange(2, 70), P.CONCRETE[4], 0.85)
    save(cv, "petrol/forecourt")


# ------------------------------------------------------------ the inside
W_IN = 248
ROOF = -84
OFFSET = (-48, -124)
SIZE = (W_IN + 96, 152)
SOLIDS = [
    [0, ROOF, 8, 92],                    # left outer wall
    [240, ROOF, 8, 92],                  # right outer wall
    [-48, 0, W_IN + 96, 12],             # the floor slab and the ground outside
    [0, ROOF - 8, W_IN, 8],              # the flat roof
]
OCCLUDERS = [[159, -84, 3, 30], [207, -84, 3, 30]]
DOORS = {"front": [74, 0], "back": [228, 0]}
HIDE = [{"kind": "counter", "pos": [36, 0]}, {"kind": "cupboard", "pos": [220, 0]}]
SAFE = [186, 0]
LIGHTS = [
    {"kind": "dawn", "pos": [74, -40]},
    {"kind": "dawn", "pos": [24, -56]},
    {"kind": "dawn", "pos": [194, -66]},
]
PICKUPS = [{"kind": "bottle", "pos": [112, 0]}, {"kind": "bottle", "pos": [232, 0]}]
ROOMS = [{"name": "shop", "rect": [8, ROOF, 152, -ROOF]}, {"name": "office", "rect": [160, ROOF, 48, -ROOF]},
         {"name": "store", "rect": [208, ROOF, 32, -ROOF]}]


def interior():
    s = Section(OFFSET, SIZE)
    n = fbm(751, 128)
    rng = random.Random(752)
    # Outside, either side: the forecourt in the dark, a grey dawn sky.
    for y in range(OFFSET[1], 12):
        for x in range(OFFSET[0], OFFSET[0] + SIZE[0]):
            if 0 <= x < W_IN and y >= ROOF - 8:
                continue
            if y < 0:
                k = (y - OFFSET[1]) / -OFFSET[1]
                s.px(x, y, P.DAWN_SKY.at(0.1 + k * 0.6, x, y), 0.4)
            else:
                s.px(x, y, P.CONCRETE.at(0.3, x, y), 0.6)
    # The shop: painted block walls, a suspended ceiling.
    for y in range(ROOF, 0):
        for x in range(8, 240):
            v = 0.45 + (n(x * 2, y * 2) - 0.5) * 0.1 - clamp((y + 14) / 14.0) * 0.15
            ramp = P.PLASTER if x < 160 else P.WALLPAPER_COLD if x < 208 else P.CELLAR
            if x < 160 and (y + 84) % 8 == 7:
                v -= 0.08                                        # block courses
            s.px(x, y, ramp.at(v, x, y), 0.4)
    for x in range(8, 160):                                      # ceiling tiles, a strip light dead
        for y in range(ROOF, ROOF + 4):
            s.px(x, y, P.PLASTER.at(0.6 if (x % 24) else 0.3, x, y), 0.6)
    for t in range(14):                                          # a strip light hanging by one end
        s.px(100 + t, ROOF + 4 + t // 2, P.UPVC[2], 0.8)
        s.px(100 + t, ROOF + 5 + t // 2, P.UPVC[0], 0.6)
    # The counter, the till, the cigarette gantry behind with its shutters down.
    s.box(14, -24, 48, 24, P.WOOD_FURN, seed=753, base=0.4, edge=0.15)
    s.rect(12, -26, 52, 2, P.KITCHEN[3], 0.95)
    s.box(40, -34, 12, 8, P.TYRE, seed=754, base=0.6, edge=0.1)  # the till, drawer out
    s.rect(52, -28, 6, 2, P.TYRE[2], 0.8)
    for y in range(-70, -40):
        for x in range(12, 64):
            s.px(x, y, P.TIN.at([0.5, 0.4, 0.25, 0.1][(y + 70) % 4], x, y), 0.85)
    # The front door (its inside), dawn coming in through its glass.
    s.rect(64, -56, 22, 56, ALU[1], 0.85)
    s.rect(66, -54, 18, 50, P.DAWN_SKY[2], 0.3)
    s.rect(66, -28, 18, 2, ALU[3], 0.95)
    # A shelf unit pulled over, the stock across the floor.
    for t in range(40):
        x = 94 + t
        y = -4 - int(t * 0.18)
        for k in range(5):
            s.px(x, y + k - 2, P.KITCHEN.at(0.5 - k * 0.08, x, y), 0.8)
    for _ in range(40):
        x = rng.randrange(88, 156)
        c = rng.choice((P.PAPER[0], P.KITCHEN[2], P.TAPE_BLUE[1], P.WINDOW_TV[1], (52, 46, 38)))
        s.rect(x, -2 - rng.randrange(2), 2, 2, c, 0.7)
    # The fridges along the back: glass doors, dead, one hanging open.
    for i in range(4):
        x0 = 96 + i * 15
        s.box(x0, -66, 14, 52, P.KITCHEN, seed=760 + i, base=0.35, edge=0.15)
        s.rect(x0 + 2, -63, 10, 44, GLASS_IN[1], 0.25)
        for sy in (-50, -38, -26):
            s.rect(x0 + 2, sy, 10, 1, P.KITCHEN[2], 0.6)
        if i in (0, 2):
            s.rect(x0 + 3, -37, 3, 4, P.WINDOW_TV[0], 0.5)       # a bottle left on a shelf
    s.rect(141, -66, 4, 52, P.KITCHEN[1], 0.7)                   # one door swung out (edge on)
    for x in range(100, 156):                                    # water from them, across the floor
        if bayer(x, 0) < 0.2:
            s.px(x, -1, (30, 34, 42), 0.1)
    # The office: a desk, a dead monitor, the safe, the camp bed, a window.
    s.box(164, -20, 22, 20, P.WOOD_FURN, seed=770, base=0.35, edge=0.15)
    s.rect(162, -22, 26, 2, P.WOOD_FURN[3], 0.95)
    s.box(168, -34, 12, 10, P.TYRE, seed=771, base=0.5, edge=0.12)
    s.rect(170, -32, 8, 6, GLASS_IN[1], 0.3)
    s.box(188, -10, 18, 10, P.FABRIC, seed=772, base=0.35, edge=0.1)   # the camp bed: you sleep here
    s.rect(190, -12, 6, 3, P.PAPER[1], 0.6)                      # a rolled-up coat for a pillow
    s.rect(188, -68, 14, 10, P.UPVC[1], 0.8)                     # the window, high and small
    s.rect(190, -66, 10, 6, P.DAWN_SKY[3], 0.3)
    s.rect(166, -66, 12, 16, P.PAPER[0], 0.5)                    # a calendar, stopped
    s.rect(168, -62, 8, 1, P.RED[0], 0.6)
    # The store: boxes, a mop and bucket, the back door.
    for i, (bx, by, bw, bh) in enumerate(((210, -14, 12, 14), (212, -24, 10, 10), (226, -10, 8, 10))):
        s.box(bx, by, bw, bh, P.FENCE_WOOD, seed=780 + i, base=0.45, edge=0.15)
    s.rect(220, -70, 18, 64, P.SKIRTING[1], 0.85)                # the back door
    s.box(222, -68, 14, 62, P.DOOR_PAINT[2], seed=783, base=0.4, edge=0.12)
    s.rect(224, -40, 10, 2, P.LAMP_METAL[3], 0.95)               # its push bar
    # Partitions: doorways through.
    for px_ in (160, 208):
        for y in range(ROOF, -54):
            for x in range(px_ - 1, px_ + 2):
                s.px(x, y, P.PLASTER.at(0.4, x, y), 0.8)
        for y in range(-54, 0):
            s.px(px_ - 2, y, P.SKIRTING[1], 0.85)
            s.px(px_ + 2, y, P.SKIRTING[0], 0.7)
    # The cut: walls, roof, floor.
    for x0 in (0, 240):
        for y in range(ROOF - 8, 12):
            for x in range(x0, x0 + 8):
                v = 0.35 + (n(x * 3, y * 3) - 0.5) * 0.2 + (0.25 if x in (x0, x0 + 7) else 0)
                s.px(x, y, P.CONCRETE.at(v, x, y), 0.9)
    for y in range(ROOF - 8, ROOF):
        for x in range(0, W_IN):
            s.px(x, y, P.CONCRETE.at(0.5 if y == ROOF - 8 else 0.25, x, y), 0.9)
    for y in range(0, 12):
        for x in range(OFFSET[0], OFFSET[0] + SIZE[0]):
            s.px(x, y, P.CONCRETE.at(0.55 if y == 0 else 0.2 - y * 0.01, x, y), 0.9 if y == 0 else 0.5)
    for x in range(8, 240):                                      # floor tiles in section: a line on top
        s.px(x, 0, P.KITCHEN_TILE.at(0.6 if x % 12 else 0.3, x, 0), 0.95)
    save(s.cv, "interior/petrol")
    layout = {
        "canvas_offset": list(OFFSET), "size": [W_IN, 12 - (ROOF - 8)],
        "solids": SOLIDS, "platforms": [], "occluders": OCCLUDERS,
        "stairs": [], "ladders": [], "doors": DOORS, "hide": HIDE, "safe_spot": SAFE,
        "lights": LIGHTS, "pickups": PICKUPS, "rooms": ROOMS,
        "floors": {"ground": 0},
    }
    with open(os.path.join(ART, "interior", "petrol.json"), "w") as f:
        json.dump(layout, f, indent=1)
    print("wrote art/interior/petrol.json")


def rear():
    """The back of the shop, from the field behind it: blank brick under a
    flat roof's coping, the office's small barred window, a drainpipe, the
    store's steel back door (x 200..222: the way out once it's dark), and a
    big commercial bin on its wheels."""
    W, H = 256, 124
    cv = Canvas(W, H)
    n = fbm(711, 128)
    _bricks(cv, 0, 6, W, H - 6, 712)
    for y in range(0, 6):                                        # the coping
        for x in range(W):
            v = 0.62 - y * 0.07 + (n(x, y * 4) - 0.5) * 0.12
            cv.px(x, y, P.CONCRETE.at(v, x, y), 0.9)
    for x in range(W):
        cv.px(x, 6, P.CONCRETE_STAIN[0], 0.6)
    # The office window, high and small: dark glass behind bars.
    cv.rect(118, 30, 36, 2, P.CONCRETE[4], 0.9)                  # the lintel
    for y in range(32, 56):
        for x in range(120, 152):
            cv.px(x, y, GLASS_IN.at(0.3 + (n(x * 3, y * 3) - 0.5) * 0.3 + (0.25 if x - y > 96 else 0), x, y), 0.6)
    for x in range(121, 152, 5):
        for y in range(32, 56):
            cv.px(x, y, P.LAMP_METAL[2], 0.9)
    cv.rect(118, 56, 36, 2, P.CONCRETE[3], 0.9)                  # the sill
    # The drainpipe from the gutter to the ground, its brackets.
    for y in range(4, H):
        for x, v in ((92, 0.3), (93, 0.55), (94, 0.4)):
            cv.px(x, y, P.LAMP_METAL.at(v, x, y), 0.9)
    for y in range(20, H, 26):
        cv.rect(91, y, 5, 2, P.LAMP_METAL[3], 0.9)
    # The back door: steel in a concrete frame, a step, scuffs at kick height.
    cv.rect(197, 48, 28, 3, P.CONCRETE[4], 0.9)
    for y in range(51, H):
        cv.px(197, y, P.CONCRETE[3], 0.9)
        cv.px(224, y, P.CONCRETE[1], 0.9)
    bevel_box(cv, 198, 51, 26, H - 51, P.DOOR_PAINT[2], seed=713, base=0.4, edge=0.12, height=0.8)
    for y in range(58, H - 4, 18):
        cv.rect(201, y, 20, 1, P.DOOR_PAINT[2][0], 0.5)
    cv.rect(219, 86, 2, 6, P.CHROME[1], 0.95)                    # the handle
    for x in range(200, 222):
        if n(x * 5, 7) > 0.55:
            cv.darken(x, H - 14 + int(n(x, 3) * 6), 0.7)
    # The bin: a big dark box, its lid, wheels, a split bag beside it.
    bevel_box(cv, 18, 82, 58, 38, P.BIN, seed=714, base=0.4, edge=0.15, height=0.8)
    cv.rect(16, 79, 62, 4, P.BIN[3], 0.95)
    cv.rect(16, 83, 62, 1, P.BIN[0], 0.5)
    for wx in (22, 66):
        cv.rect(wx, 120, 6, 4, P.TYRE[1], 0.9)
    bevel_box(cv, 80, 108, 16, 16, P.BIN_BAG, seed=715, base=0.4, edge=0.2, height=0.7)
    # Grime up from the ground.
    for y in range(H - 10, H):
        for x in range(W):
            if bayer(x, y) < (y - H + 10) * 0.07:
                cv.darken(x, y, 0.8)
    save(cv, "petrol/rear")


def build():
    shop()
    rear()
    canopy()
    pumps()
    totem()
    forecourt()
    interior()
