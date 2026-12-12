"""The farm up the track (chapter two, beat e): the farmhouse, the barn, the
yard. The farm's dead are out here somewhere, and one of the line's.

Street lane (stand on the floor y 0):
  farm/house       256x210 the farmhouse front: render gone grey, stone quoins, a porch, ivy
  farm/barn        288x200 a corrugated tin barn: the big door slid half open, rust, sheets gone
  farm/bales       88x58   wrapped round bales stacked end on (hide behind them)
  farm/trough      44x18   a galvanised water trough
  farm/yard_lamp   34x120  a lamp on a pole over the yard (scenes/world/yard_lamp.gd lights it)
Inside lane (cross-sections, like No. 14):
  interior/farmhouse (+ .json)  kitchen with the range and the table, stairs up from it, the
                                front room; two bedrooms, the loft. A lamp left burning.
  interior/barn      (+ .json)  one tall dark space, the hayloft on a ladder, hay, a tractor
"""
import json
import math
import os
import random

from .core import Canvas, Ramp, fbm, bayer, clamp, mix, bevel_box, save, ART
from . import palette as P
from .interior import Section, wallpaper, floorboards, partition
from .street import window


def _write_layout(name, layout):
    with open(os.path.join(ART, "interior", name + ".json"), "w") as f:
        json.dump(layout, f, indent=1)
    print("wrote art/interior/%s.json" % name)


def _slate_roof(cv, x0, x1, y0, y1, n):
    for y in range(y0, y1):
        for x in range(x0, x1):
            if y < y0 + 4:
                cv.px(x, y, P.SLATE.at(0.2 + (0.3 if y == y0 else 0), x, y), 0.9)
                continue
            row = (y - y0 - 4) // 5
            off = 3 if row % 2 else 0
            v = 0.3 + (y - y0) * 0.005 + (n(x, y) - 0.5) * 0.25
            h = 0.75
            if (y - y0 - 4) % 5 == 4 or (x + off) % 7 == 0:
                v -= 0.18
                h = 0.4
            if n(x * 3 + 50, y * 3) > 0.7:
                v += 0.12                                        # lichen, moss
            cv.px(x, y, P.SLATE.at(v, x, y), h)


def _tin(cv, x0, y0, w, h, n, rust=0.68, vertical=True):
    """Corrugated tin: ridges every 4 px, rust running down from the laps."""
    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w):
            k = (x if vertical else y) % 4
            v = [0.6, 0.45, 0.25, 0.35][k] + (n(x * 2, y) - 0.5) * 0.15
            col = P.TIN.at(v, x, y)
            r = n(x * 1.5 + 40, y * 0.6) * 0.7 + n(x * 6, y * 2) * 0.3
            if r > rust and bayer(x, y) < (r - rust) * 8 - 0.3:
                col = P.RUST.at(v * 0.55 + (r - rust) * 0.4, x, y)
            cv.px(x, y, col, 0.9 - k * 0.12)


# ------------------------------------------------------------ outside
def house():
    """The farmhouse: two storeys of render over stone, gone grey and green
    at the foot, quoins at the corners, a slate roof with a chimney at each
    end, a stone porch, ivy up the left, the windows dark and deep."""
    W, H = 256, 210
    cv = Canvas(W, H)
    n = fbm(801, 128)
    rng = random.Random(802)
    for x0 in (8, 230):                                          # chimneys
        for y in range(0, 24):
            for x in range(x0, x0 + 18):
                v = 0.4 + (n(x * 3, y * 3) - 0.5) * 0.3 + (0.2 if x == x0 else -0.15 if x == x0 + 17 else 0)
                cv.px(x, y, P.DRYSTONE.at(v, x, y), 0.9)
        for px_ in (x0 + 3, x0 + 11):
            cv.rect(px_, 0, 4, 3, P.BRICK_DARK[2], 0.9)
    _slate_roof(cv, 0, W, 18, 62, n)
    for x in range(W):
        cv.px(x, 60, P.LAMP_METAL[1], 0.6)                       # the gutter
        cv.px(x, 61, P.LAMP_METAL[0], 0.5)
    # Render: grey, damp creeping up green-black from the ground.
    for y in range(62, H):
        for x in range(W):
            v = 0.5 + (n(x * 2, y * 2) - 0.5) * 0.18
            damp = clamp((y - (H - 40)) / 40.0)
            col = P.RENDER.at(v - damp * 0.3, x, y)
            if damp > 0 and n(x * 4, y * 4) < damp * 0.8:
                col = P.HEDGE.at(0.25 - damp * 0.1, x, y)
            cv.px(x, y, col, 0.6)
    for x0 in (0, W - 10):                                       # quoins
        for i, y in enumerate(range(62, H, 9)):
            w = 10 if i % 2 == 0 else 7
            xs = x0 if x0 == 0 else W - w
            bevel_box(cv, xs, y, w, 8, P.DRYSTONE, seed=810 + i + x0, base=0.5, edge=0.2, height=0.95)
    # Windows: deep stone reveals, sash bars. Dark (a lit one is a WindowLight).
    for (x, y, w, h, style) in ((36, 82, 28, 34, "curtain"), (114, 82, 28, 34, "dark"), (192, 82, 28, 34, "broken"),
                                (36, 140, 30, 38, "dark"), (190, 140, 30, 38, "curtain")):
        cv.rect(x - 4, y - 4, w + 8, h + 8, P.RENDER[0], 0.3)    # the reveal
        window(cv, x, y, w, h, style, seed=820 + x + y)
    # The porch: a small gabled roof of slate on stone cheeks, the door.
    for y in range(120, 132):
        for x in range(104 + (131 - y), 152 - (131 - y)):
            cv.px(x, y, P.SLATE.at(0.35 + (131 - y) * 0.02, x, y), 0.85)
    for x0 in (104, 144):
        for y in range(132, H):
            for x in range(x0, x0 + 8):
                v = 0.45 + (n(x * 3, y * 3) - 0.5) * 0.3 + (0.15 if (y // 7 + x // 4) % 2 else 0)
                cv.px(x, y, P.DRYSTONE.at(v, x, y), 0.9)
    cv.rect(112, 132, 32, H - 132, (5, 5, 6), 0.0)              # inside the porch: dark
    bevel_box(cv, 116, 142, 24, 66, P.DOOR_PAINT[0], seed=830, base=0.45, edge=0.12, height=0.75)
    for (px_, py_) in ((119, 146), (129, 146), (119, 176), (129, 176)):
        cv.rect(px_, py_, 8, 26, P.DOOR_PAINT[0][1], 0.55)
    cv.px(136, 178, P.CHROME[2], 1.0)
    cv.rect(110, 206, 36, 4, P.DRYSTONE[2], 0.9)                 # the step, worn
    cv.rect(150, 200, 8, 6, P.LAMP_METAL[2], 0.85)               # a boot scraper
    # Ivy up the left: dense at the foot, reaching to the gutter.
    for y in range(64, H):
        reach = 46 - (H - y) * 0.18
        for x in range(0, int(max(6, reach + 10 * n(0, y * 3)))):
            if n(x * 5, y * 5) > 0.42:
                v = 0.15 + (n(x * 9, y * 9) - 0.5) * 0.5 + (0.2 if n(x * 9, y * 9 + 3) > 0.6 else 0)
                cv.px(x, y, P.HEDGE.at(v, x, y), 0.7)
    for y in range(62, H):                                       # the downpipe
        cv.px(W - 16, y, P.LAMP_METAL[2], 0.9)
        cv.px(W - 15, y, P.LAMP_METAL[1], 0.8)
    save(cv, "farm/house")


def barn():
    """A long tin barn side on: corrugated walls rusting from the laps, a
    pitched tin roof with two sheets gone, the big door slid half open on its
    rail (hay inside, in the dark), a small door, a lamp bracket."""
    W, H = 288, 200
    cv = Canvas(W, H)
    n = fbm(841, 128)
    rng = random.Random(842)
    for y in range(20, 64):                                      # the roof, sloping toward you
        for x in range(W):
            k = (y - 20) / 44.0
            v = [0.55, 0.42, 0.22, 0.32][(x + int(k * 2)) % 4] * (0.75 + k * 0.4) + (n(x * 2, y) - 0.5) * 0.12
            col = P.TIN.at(v, x, y)
            r = n(x * 0.8 + 70, y * 1.4)
            if r > 0.66 and bayer(x, y) < (r - 0.66) * 8 - 0.2:
                col = P.RUST.at(v * 0.6, x, y)
            cv.px(x, y, col, 0.85)
    for x in range(W):
        cv.px(x, 20, P.TIN[4], 0.95)                             # the ridge cap
        cv.px(x, 21, P.TIN[2], 0.9)
        cv.px(x, 63, P.TIN[0], 0.4)
    for x0 in (60, 196):                                         # sheets gone: the dark inside
        for y in range(26, 62):
            for x in range(x0, x0 + 18):
                cv.px(x, y, (4, 4, 5) if not (x - x0) % 6 == 0 else P.JOIST[0], 0.1)
    _tin(cv, 0, 64, W, H - 64, n)
    # The big door: the opening (dark, hay bales stacked in it), the door
    # slid back over the wall on its top rail.
    for y in range(92, H):
        for x in range(176, 256):
            cv.px(x, y, (4, 4, 5), 0.0)
    for i, (bx, by) in enumerate(((182, 168), (208, 168), (234, 168), (195, 142), (221, 142))):
        bevel_box(cv, bx, by, 24, 26, P.HAY, seed=850 + i, base=0.25, edge=0.12, height=0.7)
        for y in range(by + 3, by + 24, 5):
            cv.rect(bx + 2, y, 20, 1, P.HAY[0], 0.4)            # the strings
    for y in range(92, 196):                                     # the door itself, slid left
        for x in range(112, 178):
            k = x % 4
            v = [0.62, 0.48, 0.28, 0.38][k] + (n(x * 2 + 9, y) - 0.5) * 0.15
            cv.px(x, y, P.TIN.at(v, x, y), 0.95)
    for x in range(108, 262):                                    # the rail, its rollers
        cv.px(x, 88, P.LAMP_METAL[3], 0.95)
        cv.px(x, 89, P.LAMP_METAL[1], 0.8)
    for x in (120, 168):
        cv.rect(x, 89, 3, 4, P.LAMP_METAL[2], 0.9)
    for y in range(92, 196):                                     # its frame
        cv.px(112, y, P.TIN[0], 0.6)
        cv.px(177, y, P.TIN[4], 0.95)
    # The small door, padlocked.
    bevel_box(cv, 34, 126, 24, 74, P.CREOSOTE, seed=860, base=0.45, edge=0.15, height=0.8)
    cv.rect(54, 160, 3, 4, P.LAMP_METAL[3], 0.95)
    # Rust running down from the laps, a dent at hip height.
    for x in range(W):
        if n(x * 4, 3) > 0.68:
            L = int(n(x * 7, 9) * 60)
            for y in range(64, 64 + L):
                if bayer(x, y) < -0.25 and cv.get(x, y) not in (None, (4, 4, 5)):
                    cv.px(x, y, P.RUST[0], 0.7)
    for y in range(H - 10, H):                                   # mud splashed up the bottom
        for x in range(W):
            if bayer(x, y) < (y - H + 10) * 0.09 and cv.get(x, y) != (4, 4, 5):
                cv.px(x, y, P.MUD.at(0.3, x, y), 0.6)
    save(cv, "farm/barn")


def bales():
    """Round bales in black wrap, stacked end on: two, one on top. The wrap
    catches the light in curved sheens; a tear shows the hay."""
    W, H = 88, 58
    cv = Canvas(W, H)
    n = fbm(871, 64)
    for (cx, cy) in ((22, 43), (64, 43), (43, 18)):
        r = 14
        for y in range(cy - r, cy + r + 1):
            for x in range(cx - r, cx + r + 1):
                d = math.hypot(x - cx, y - cy)
                if d > r + 0.4:
                    continue
                ang = math.atan2(y - cy, x - cx)
                ring = (d / r)
                v = 0.25 + (0.5 if -2.6 < ang < -1.4 and 0.55 < ring < 0.85 else 0) + (n(x * 4, y * 4) - 0.5) * 0.2
                v -= ring * 0.15
                if d > r - 1:
                    v = 0.1
                cv.px(x, y, P.BALE_WRAP.at(v, x, y), 0.9 - ring * 0.3)
        cv.px(cx, cy, P.BALE_WRAP[0], 0.4)                       # the centre where the wrap gathers
    for y in range(36, 44):                                      # a tear in the right one
        for x in range(66, 74):
            if n(x * 7, y * 7) > 0.45:
                cv.px(x, y, P.HAY.at(0.4 + (n(x * 9, y * 9) - 0.5) * 0.6, x, y), 0.6)
    save(cv, "farm/bales")


def trough():
    """A galvanised water trough on the yard, black water in it."""
    W, H = 44, 18
    cv = Canvas(W, H)
    for y in range(2, H):
        for x in range(1, W - 1):
            v = 0.55 - (y - 2) * 0.025 + (0.2 if y == 2 else 0) - (0.2 if x in (1, W - 2) else 0)
            if (x - 1) % 8 == 0:
                v -= 0.1
            cv.px(x, y, P.TIN.at(v, x, y), 0.85)
    cv.rect(3, 3, W - 6, 2, (8, 9, 12), 0.1)                     # the water's surface
    cv.rect(10, 3, 6, 1, P.MOON_RIM[0], 0.1)
    cv.px(30, 9, P.RUST[1], 0.7)
    save(cv, "farm/trough")


def yard_lamp():
    """A lamp on a pole over the yard: a creosoted pole, a swan-neck bracket,
    an enamel shade with a bare bulb under it. 34x120, the foot at x 6.
    The lens (for the light) is at (28, 15)."""
    W, H = 34, 120
    cv = Canvas(W, H)
    for y in range(6, H):
        for x in range(4, 9):
            v = [0.2, 0.42, 0.5, 0.35, 0.15][x - 4] - (0.1 if y % 17 == 0 else 0)
            cv.px(x, y, P.CREOSOTE.at(v, x, y), 0.85)
    for t in range(22):                                          # the bracket
        x = 8 + t
        y = 10 - int(6 * math.sin(math.pi * t / 30))
        cv.px(x, y, P.LAMP_METAL[3], 0.9)
        cv.px(x, y + 1, P.LAMP_METAL[1], 0.7)
    for x in range(22, 34):                                      # the shade, a shallow cone
        w = 6 - abs(x - 28)
        for y in range(10, 10 + max(1, w)):
            cv.px(x, y, P.UPVC.at(0.6 - (y - 10) * 0.1, x, y), 0.9)
    cv.rect(27, 14, 3, 2, P.CANDLE[0], 0.9)                      # the bulb (the glow is a game overlay)
    for y in (30, 31, 60, 61):                                   # cable cleats down the pole
        cv.px(9, y, P.TYRE[2], 0.8)
    save(cv, "farm/yard_lamp")
    with open(os.path.join(ART, "farm", "yard_lamp.json"), "w") as f:
        json.dump({"size": [W, H], "foot": [6, H], "lens": [28, 15]}, f, indent=1)


# ------------------------------------------------------------ the farmhouse inside
FH_W = 256
FF, CEIL = -84, -160
FH_OFF = (-112, -236)
FH_SIZE = (FH_W + 224, 236 + 28)
FH_APEX = (128, -222)


def farmhouse_inside():
    s = Section(FH_OFF, FH_SIZE)
    n = fbm(881, 128)
    rng = random.Random(882)
    # Outside: the yard at night either side, the sky over the roof.
    for y in range(FH_OFF[1], 28):
        for x in range(FH_OFF[0], FH_OFF[0] + FH_SIZE[0]):
            if y < 0:
                k = (y - FH_OFF[1]) / -FH_OFF[1]
                s.px(x, y, P.COUNTRY_SKY.at(0.1 + k * 0.7, x, y), 0.4)
            else:
                s.px(x, y, P.MUD.at(0.25 + (n(x * 3, y * 3) - 0.5) * 0.3, x, y), 0.5)
    # The roof in section: slate on rafters, the dark loft.
    ax, ay = FH_APEX
    for x in range(-6, FH_W + 6):
        k = abs(x - ax) / (ax + 6)
        top = int(ay + (CEIL - 8 - ay) * k)
        for y in range(top, CEIL - 8):
            d = y - top
            col = P.SLATE.at(0.5 - d * 0.15, x, y) if d < 3 else P.JOIST.at(0.5, x, y) if d < 6 else \
                P.JOIST.at(0.08 + bayer(x, y) * 0.06, x, y)
            s.px(x, y, col, 0.9 if d < 6 else 0.3)
    for x0 in (14, 222):                                         # chimney stacks through the roof
        for y in range(-250, CEIL - 8):
            for x in range(x0, x0 + 18):
                if s.get(x, y) is not None or y > -238:
                    s.px(x, y, P.DRYSTONE.at(0.35 + (n(x * 3, y * 3) - 0.5) * 0.3, x, y), 0.9)
    s.box(150, CEIL - 26, 20, 18, P.FENCE_WOOD, seed=883, base=0.35)          # boxes in the loft
    # Walls: whitewash in the kitchen, paper in the front room, upstairs.
    for y in range(-76, 0):
        for x in range(8, 128):
            v = 0.5 + (n(x * 2, y * 2) - 0.5) * 0.15 - clamp((y + 16) / 16.0) * 0.2
            s.px(x, y, P.RENDER.at(v, x, y), 0.4)
    wallpaper(s, 128, -76, 120, 76, P.WALLPAPER, 884)
    wallpaper(s, 8, FF - 68, 96, 68, P.WALLPAPER_COLD, 885)
    wallpaper(s, 104, FF - 68, 48, 68, P.WALLPAPER, 886, motif=False)
    wallpaper(s, 152, FF - 68, 96, 68, P.WALLPAPER, 887)
    # Kitchen: the range in the chimney breast, the table, the dresser.
    s.box(8, -76, 40, 76, P.DRYSTONE, seed=888, base=0.4, edge=0.1, height=0.7)
    s.rect(12, -40, 32, 40, (6, 5, 5), 0.0)                      # the inglenook
    s.box(14, -24, 28, 24, P.LAMP_METAL, seed=889, base=0.25, edge=0.15)       # the range, cold
    s.rect(14, -26, 28, 2, P.CHROME[1], 0.95)
    s.rect(18, -16, 8, 6, P.LAMP_METAL[0], 0.4)
    s.rect(30, -16, 8, 6, P.LAMP_METAL[0], 0.4)
    s.rect(8, -44, 40, 4, P.WOOD_FURN[3], 0.95)                  # the beam over it
    s.box(54, -16, 44, 4, P.WOOD_FURN, seed=890, base=0.55, edge=0.15)        # the table
    for x in (56, 94):
        s.rect(x, -12, 2, 12, P.WOOD_FURN[2], 0.85)
    s.box(50, -22, 6, 22, P.WOOD_FURN, seed=891, base=0.4)                    # a chair, pulled out
    s.rect(70, -22, 6, 6, P.CANDLE[1], 0.7)                      # the oil lamp on the table, still going
    s.rect(71, -25, 4, 3, P.UPVC[3], 0.6)
    for i in range(3):                                           # plates left out
        s.rect(80 + i * 5, -17, 4, 1, P.PAPER[1], 0.7)
    s.box(100, -56, 24, 56, P.WOOD_FURN, seed=892, base=0.35, edge=0.12)      # the dresser
    for sy in (-48, -38):
        s.rect(102, sy, 20, 1, P.WOOD_FURN[3], 0.9)
        for k in range(4):
            s.rect(103 + k * 5, sy - 6, 3, 6, P.PAPER[0], 0.7)   # plates on the rack
    s.rect(58, -56, 22, 24, P.UPVC[1], 0.8)                      # the window over the sink
    s.rect(60, -54, 18, 20, P.WINDOW_DARK[1], 0.25)
    s.rect(68, -54, 2, 20, P.UPVC[0], 0.7)
    s.rect(54, -30, 30, 2, P.KITCHEN[2], 0.9)                    # the sink's ledge
    # The stairs, up out of the kitchen against the back wall.
    bx, by = 76, 0
    tx, ty = 128, FF
    for i in range(12):
        x = bx + (tx - bx) * i / 12
        y = by + (ty - by) * (i + 1) / 12
        s.rect(int(x), int(y), 6, 2, P.FLOORBOARD[3], 0.9)
        s.rect(int(x), int(y) + 2, 6, 5, P.FLOORBOARD[1], 0.7)
    for x in range(bx, tx + 1):
        yy = by + (ty - by) * (x - bx) / (tx - bx)
        for t in range(3):
            s.px(x, int(yy) + 7 + t, P.WOOD_FURN[2], 0.85)
        for y in range(int(yy) + 10, 0):
            s.px(x, y, P.WOOD_FURN.at(0.25 + bayer(x, y) * 0.08, x, y), 0.5)   # boarded under: the pantry
    s.box(98, -30, 14, 30, P.WOOD_FURN, seed=893, base=0.42, edge=0.15)        # the pantry door
    s.px(109, -15, P.CHROME[2], 1.0)
    # The front room: the fire, an armchair, a clock stopped, the front door.
    s.box(150, -76, 30, 76, P.DRYSTONE, seed=894, base=0.38, edge=0.1, height=0.7)
    s.rect(154, -26, 22, 26, (6, 5, 5), 0.0)
    s.rect(152, -30, 26, 4, P.WOOD_FURN[3], 0.95)
    s.box(186, -18, 24, 18, P.FABRIC, seed=895, base=0.4, edge=0.15)          # armchair
    s.box(186, -28, 6, 28, P.FABRIC, seed=896, base=0.35, edge=0.1)
    s.box(134, -60, 12, 36, P.WOOD_FURN, seed=897, base=0.45, edge=0.12)      # a grandfather clock
    s.rect(136, -56, 8, 8, P.PAPER[1], 0.7)
    s.rect(212, -56, 22, 56, P.SKIRTING[1], 0.85)                # the front door
    s.box(214, -54, 18, 54, P.DOOR_PAINT[0], seed=898, base=0.45, edge=0.12)
    s.px(229, -27, P.CHROME[2], 1.0)
    # Upstairs: a bed and the wardrobe on the left, the landing, the big
    # bedroom on the right (the safe spot), windows.
    s.box(14, FF - 12, 40, 12, P.WOOD_FURN, seed=900, base=0.35, edge=0.15)
    s.box(15, FF - 16, 38, 5, P.FABRIC, seed=901, base=0.5, edge=0.1, height=0.6)
    s.box(64, FF - 56, 18, 56, P.WOOD_FURN, seed=902, base=0.42, edge=0.15)   # the wardrobe
    s.rect(72, FF - 54, 1, 52, P.WOOD_FURN[0], 0.3)
    s.rect(28, FF - 56, 22, 26, P.UPVC[1], 0.8)
    s.rect(30, FF - 54, 18, 22, P.WINDOW_DARK[1], 0.25)
    for x in range(104, 152):                                    # the landing's banister
        s.px(x, FF - 18, P.WOOD_FURN[3], 0.95)
        if x % 6 == 0:
            for y in range(FF - 17, FF):
                s.px(x, y, P.WOOD_FURN[2], 0.85)
    s.box(190, FF - 14, 50, 14, P.WOOD_FURN, seed=903, base=0.35, edge=0.15)  # a double bed, iron ends
    s.box(191, FF - 18, 48, 5, P.PAPER, seed=904, base=0.25, edge=0.1, height=0.6)
    for x in (189, 240):
        s.rect(x, FF - 26, 2, 26, P.LAMP_METAL[3], 0.9)
    s.rect(160, FF - 58, 24, 28, P.UPVC[1], 0.8)
    s.rect(162, FF - 56, 20, 24, P.WINDOW_DARK[1], 0.25)
    s.box(166, FF - 16, 12, 16, P.WOOD_FURN, seed=905, base=0.4)              # a chair, a coat on it
    s.rect(165, FF - 22, 14, 8, P.FATIGUES[2], 0.6)              # (it's one of the line's)
    s.rect(170, FF - 20, 3, 2, P.RED[1], 0.7)                    # its armband
    # The cut: walls, floors.
    for x0 in (0, FH_W - 8):
        for y in range(CEIL - 8, 12):
            for x in range(x0, x0 + 8):
                v = 0.35 + (n(x * 3, y * 3) - 0.5) * 0.25 + (0.25 if x in (x0, x0 + 7) else 0)
                s.px(x, y, P.DRYSTONE.at(v, x, y), 0.9)
    floorboards(s, 8, FF, FH_W - 16, 8, 906)
    floorboards(s, 8, CEIL - 8, FH_W - 16, 8, 907)
    for x in range(76, 128):                                     # the stairwell: open
        for y in range(FF + 2, FF + 8):
            s.cv.c[y + s.oy][x + s.ox] = None
    for y in range(0, 12):                                       # stone flags on the earth
        for x in range(FH_OFF[0], FH_OFF[0] + FH_SIZE[0]):
            inside = 0 <= x < FH_W
            v = (0.55 if y == 0 else 0.3 - y * 0.015) + ((n(x * 2, y) - 0.5) * 0.2 if inside else -0.1)
            s.px(x, y, P.DRYSTONE.at(v, x, y) if inside else P.MUD.at(v, x, y), 0.9 if y == 0 else 0.5)
            if inside and y == 0 and x % 22 == 0:
                s.px(x, y, P.DRYSTONE[0], 0.3)
    partition(s, 128, 0, 908)
    partition(s, 104, FF, 909)
    partition(s, 152, FF, 910)
    save(s.cv, "interior/farmhouse")
    _write_layout("farmhouse", {
        "canvas_offset": list(FH_OFF), "size": [FH_W, 12 - (CEIL - 8)],
        "solids": [[0, CEIL - 8, 8, 20 - CEIL], [FH_W - 8, CEIL - 8, 8, 20 - CEIL],
                   [-112, 0, FH_W + 224, 12], [8, FF, 68, 8], [128, FF, FH_W - 136, 8],
                   [8, CEIL - 8, FH_W - 16, 8]],
        "platforms": [[76, FF, 52, 4]],
        "occluders": [[127, -76, 3, 22], [103, FF - 68, 3, 18], [151, FF - 68, 3, 18]],
        "stairs": [{"bottom": [bx, by], "top": [tx, ty]}], "ladders": [],
        "doors": {"front": [223, 0], "back": [62, 0]},
        "hide": [{"kind": "under_stairs", "pos": [105, 0]}, {"kind": "wardrobe", "pos": [73, FF]}],
        "safe_spot": [214, FF],
        "lights": [{"kind": "candle", "pos": [73, -26]}, {"kind": "moon", "pos": [69, -44]},
                   {"kind": "moon", "pos": [39, FF - 44]}, {"kind": "moon", "pos": [172, FF - 44]}],
        "pickups": [{"kind": "bottle", "pos": [40, 0]}, {"kind": "bottle", "pos": [120, FF]}],
        "rooms": [{"name": "kitchen", "rect": [8, -76, 120, 76]}, {"name": "front room", "rect": [128, -76, 120, 76]},
                  {"name": "back bedroom", "rect": [8, FF - 68, 96, 68]},
                  {"name": "landing", "rect": [104, FF - 68, 48, 68]},
                  {"name": "front bedroom", "rect": [152, FF - 68, 96, 68]}],
        "floors": {"ground": 0, "first": FF},
    })


# ------------------------------------------------------------ the barn inside
BN_W = 288
LOFT = -64
EAVES = -124
BN_OFF = (-80, -196)
BN_SIZE = (BN_W + 160, 196 + 24)
BN_APEX = (144, -176)


def barn_inside():
    s = Section(BN_OFF, BN_SIZE)
    n = fbm(921, 128)
    rng = random.Random(922)
    for y in range(BN_OFF[1], 24):                               # outside: the night, the yard
        for x in range(BN_OFF[0], BN_OFF[0] + BN_SIZE[0]):
            if y < 0:
                k = (y - BN_OFF[1]) / -BN_OFF[1]
                s.px(x, y, P.COUNTRY_SKY.at(0.1 + k * 0.7, x, y), 0.4)
            else:
                s.px(x, y, P.CONCRETE.at(0.25 + (n(x * 3, y * 3) - 0.5) * 0.2, x, y), 0.5)
    # The tin roof in section on its purlins; light through the holes.
    ax, ay = BN_APEX
    for x in range(-6, BN_W + 6):
        k = abs(x - ax) / (ax + 6)
        top = int(ay + (EAVES - ay) * k)
        for y in range(top, top + 3):
            s.px(x, y, P.TIN.at(0.5 - (y - top) * 0.15, x, y), 0.9)
    # The back wall: tin on timber rails, nearly black.
    for y in range(EAVES, 0):
        for x in range(8, BN_W - 8):
            k = x % 4
            v = [0.3, 0.22, 0.1, 0.16][k] + (n(x * 2, y) - 0.5) * 0.1
            s.px(x, y, P.TIN.at(v, x, y), 0.5)
    for ry in (-30, -90):
        for x in range(8, BN_W - 8):
            s.px(x, ry, P.CREOSOTE[2], 0.8)
            s.px(x, ry + 1, P.CREOSOTE[1], 0.7)
    for x0 in (70, 214):                                         # the gable's dark above the walls
        for y in range(EAVES - 40, EAVES):
            for x in range(x0 - 60, x0 + 60):
                if s.get(x, y) is None and 0 < x < BN_W:
                    s.px(x, y, P.JOIST.at(0.06 + bayer(x, y) * 0.04, x, y), 0.2)
    for (hx, hw) in ((86, 10), (196, 12)):                       # holes in the roof: moonlight
        k = abs(hx - ax) / (ax + 6)
        top = int(ay + (EAVES - ay) * k)
        for x in range(hx, hx + hw):
            for y in range(top - 2, top + 4):
                s.px(x, y, P.COUNTRY_SKY[3], 0.2)
    # Posts holding the loft and the roof.
    for px_ in (8, 136, 200, 272):
        for y in range(EAVES, 0):
            for x in range(px_, px_ + 6):
                s.px(x, y, P.CREOSOTE.at(0.35 + (x - px_) * 0.06, x, y), 0.85)
    # The hayloft: boards on joists, bales stacked on it, loose hay hanging off.
    for x in range(8, 136):
        for t in range(6):
            col = P.FLOORBOARD.at(0.5 - t * 0.08, x, t) if t < 2 else P.JOIST.at(0.4 if x % 18 < 3 else 0.15, x, t)
            s.px(x, LOFT + t, col, 0.9 if t < 2 else 0.6)
    for i, (bx, by) in enumerate(((14, LOFT - 18), (38, LOFT - 18), (62, LOFT - 18), (26, LOFT - 36), (50, LOFT - 36))):
        s.box(bx, by, 24, 18, P.HAY, seed=930 + i, base=0.35, edge=0.12, height=0.7)
        for y in range(by + 4, by + 16, 5):
            s.rect(bx + 2, y, 20, 1, P.HAY[0], 0.4)
    for x in range(8, 136):                                      # hay hanging over the edge
        for y in range(LOFT + 6, LOFT + 6 + int(4 * n(x * 5, 3))):
            if bayer(x, y) < 0.2:
                s.px(x, y, P.HAY.at(0.4, x, y), 0.5)
    # The ladder up to it.
    lx = 126
    for y in range(LOFT - 10, 0):
        s.px(lx - 5, y, P.WOOD_FURN[2], 0.9)
        s.px(lx + 4, y, P.WOOD_FURN[3], 0.9)
        if y % 8 == 4:
            s.rect(lx - 4, y, 8, 1, P.WOOD_FURN[3], 0.95)
    # Down below: bales by the back, the tractor, tools on the wall, a drum.
    for i, (bx, by) in enumerate(((212, -18), (236, -18), (224, -36), (250, -36))):
        s.box(bx, by, 24, 18, P.HAY, seed=940 + i, base=0.3, edge=0.12, height=0.7)
    tx = 146                                                     # the tractor: old, rusting
    paint = P.CAR_PAINT[5]
    s.box(tx + 10, -30, 34, 16, paint, seed=945, base=0.4, edge=0.15)           # bonnet, green gone grey
    s.box(tx + 40, -48, 20, 34, paint, seed=946, base=0.35, edge=0.12)          # the cab's frame
    for _ in range(30):                                          # rust coming through
        x, y = rng.randrange(tx + 10, tx + 60), rng.randrange(-46, -16)
        if s.get(x, y) in paint.cols:
            s.px(x, y, P.RUST[1], 0.7)
    s.rect(tx + 43, -45, 14, 14, (5, 5, 6), 0.1)
    for (wx, wy, r) in ((tx + 18, -8, 8), (tx + 52, -13, 13)):
        for y in range(wy - r, wy + r + 1):
            for x in range(wx - r, wx + r + 1):
                d = math.hypot(x - wx, y - wy)
                if d < r:
                    col = P.TYRE.at(0.45 - d * 0.02, x, y) if d > r * 0.5 else P.LAMP_METAL.at(0.5, x, y)
                    if d > r - 2 and (int(math.degrees(math.atan2(y - wy, x - wx))) // 20) % 2:
                        col = P.TYRE[0]                          # the tread
                    s.px(x, y, col, 0.7)
    s.rect(tx + 12, -36, 2, 6, P.LAMP_METAL[3], 0.9)             # the exhaust
    for i, x in enumerate(range(24, 120, 20)):                   # tools on the back wall
        L = 20 + (i * 7) % 14
        for y in range(-80, -80 + L):
            s.px(x, y, P.WOOD_FURN[2], 0.8)
        s.rect(x - 2, -80 + L, 5, 3, P.LAMP_METAL[2], 0.9)
    s.box(30, -14, 12, 14, P.LINE_PAINT, seed=947, base=0.35, edge=0.12)        # a drum
    # The doors: the big one at the front right (yard light through it), the back.
    s.rect(244, -92, 30, 92, (5, 5, 6), 0.0)
    s.rect(244, -94, 30, 2, P.LAMP_METAL[3], 0.95)
    s.rect(14, -60, 20, 60, P.SKIRTING[0], 0.85)
    s.box(16, -58, 16, 58, P.CREOSOTE, seed=948, base=0.4, edge=0.12)
    # The cut walls, the floor.
    for x0 in (0, BN_W - 8):
        for y in range(EAVES, 12):
            for x in range(x0, x0 + 8):
                k = (x - x0)
                s.px(x, y, P.TIN.at(0.45 if k in (0, 7) else 0.2, x, y) if k in (0, 7) else
                     P.CREOSOTE.at(0.3, x, y), 0.9)
    for y in range(0, 12):
        for x in range(BN_OFF[0], BN_OFF[0] + BN_SIZE[0]):
            v = (0.5 if y == 0 else 0.25 - y * 0.012) + (n(x * 2, y) - 0.5) * 0.15
            s.px(x, y, P.CONCRETE.at(v, x, y), 0.9 if y == 0 else 0.5)
    for _ in range(80):                                          # straw on the floor
        x = rng.randrange(8, BN_W - 8)
        s.rect(x, -1, rng.randint(2, 4), 1, P.HAY.at(0.5, x, 0), 0.7)
    save(s.cv, "interior/barn")
    _write_layout("barn", {
        "canvas_offset": list(BN_OFF), "size": [BN_W, 12 - EAVES],
        "solids": [[0, EAVES, 8, 12 - EAVES], [BN_W - 8, EAVES, 8, 12 - EAVES], [-80, 0, BN_W + 160, 12]],
        "platforms": [[8, LOFT, 128, 4]],
        "occluders": [[8, LOFT, 128, 6]],
        "stairs": [], "ladders": [{"bottom": [lx, 0], "top": [lx, LOFT]}],
        "doors": {"front": [259, 0], "back": [24, 0]},
        "hide": [{"kind": "hay", "pos": [76, LOFT]}, {"kind": "hay", "pos": [246, 0]}],
        "lights": [{"kind": "moon", "pos": [91, -150]}, {"kind": "moon", "pos": [202, -150]},
                   {"kind": "yard", "pos": [256, -50]}],
        "pickups": [{"kind": "bottle", "pos": [180, 0]}],
        "rooms": [{"name": "barn", "rect": [8, EAVES, BN_W - 16, -EAVES]},
                  {"name": "hayloft", "rect": [8, LOFT - 40, 128, 40]}],
        "floors": {"ground": 0, "loft": LOFT},
    })


def build():
    house()
    barn()
    bales()
    trough()
    yard_lamp()
    farmhouse_inside()
    barn_inside()
