"""Town at night: the street lane.

  street/ground       128x96, repeats sideways: pavement slabs, kerb, wet road
  street/facade_*     224x216 terrace fronts (brick, sash windows, slate roof)
  street/streetlight  sodium column with a swan-neck arm
  street/car_*        parked cars (hide behind them)
  street/bins         two wheelie bins
  street/barrier      the end of the road: concrete blocks and fencing
  street/sky          night sky (drawn unshaded in game)
  street/skyline      far rooftops, a tower block, aerials (parallax, unshaded)

Windows are all drawn DARK here: a lit window is a separate unshaded
overlay + a PointLight2D in the game (WindowLight), so it can glow.
"""
import random

from .core import Canvas, fbm, bayer, clamp, bevel_box, mix, save
from . import palette as P

FACADE_W, FACADE_H = 224, 216


# ----------------------------------------------------------------- ground
def ground():
    """Pavement (walked on, top at y 0), kerb, gutter, wet road, then dark."""
    W, H = 128, 96
    cv = Canvas(W, H)
    n = fbm(11, 128)
    rng = random.Random(12)
    for y in range(H):
        for x in range(W):
            if y < 13:                                        # pavement slabs
                v = 0.5 + (n(x, y) - 0.5) * 0.3 - y * 0.012
                h = 0.8
                if y == 0:
                    v, h = 0.85, 0.95                         # the worn top edge
                elif y == 1:
                    v += 0.15
                if x % 32 == 31 or (y == 7 and x % 32 > 2):
                    v, h = 0.2, 0.3                           # slab joints
                col = P.PAVEMENT.at(v, x, y)
            elif y < 19:                                      # kerb stone
                v = 0.55 - (y - 13) * 0.07 + (n(x, y) - 0.5) * 0.2
                if y == 13:
                    v = 0.8
                h = 0.85 if y < 16 else 0.6
                if x % 48 == 0:
                    v, h = 0.15, 0.3
                col = P.KERB.at(v, x, y)
            elif y < 21:                                      # gutter, wet
                col, h = P.TARMAC[0], 0.1
                if bayer(x, y) > 0.3:
                    col = P.TARMAC_SHEEN[0]
            elif y < 80:                                      # the road, receding
                d = (y - 21) / 59.0
                v = 0.55 - d * 0.35 + (n(x * 2, y) - 0.5) * 0.3
                h = 0.5 + (n(x * 3, y * 3) - 0.5) * 0.3
                col = P.TARMAC.at(v, x, y)
                # Wet: long horizontal streaks that catch the sodium.
                if n(x * 0.5, y * 4) > 0.66 and bayer(x, y) < 0.2:
                    col = P.TARMAC_SHEEN.at(0.2 + (1 - d) * 0.5, x, y)
                    h = 0.2
                # A faded centre line, dashed.
                if 52 <= y <= 53 and (x % 64) < 26:
                    col = P.ROAD_LINE.at(0.3 + (n(x, y) - 0.5), x, y) if bayer(x, y) < 0.25 else col
            else:                                             # far side: into the dark
                col = P.TARMAC.at(0.12 - (y - 80) * 0.01, x, y)
                h = 0.4
            cv.px(x, y, col, h)
    for _ in range(10):                                       # grit, gum, a dropped wrapper
        cv.px(rng.randrange(W), rng.randrange(2, 12), P.PAVEMENT[0], 0.5)
    save(cv, "street/ground")


# ----------------------------------------------------------------- facades
def _bricks(cv, x0, y0, w, h, seed, ramp=P.BRICK, damp=True):
    rng = random.Random(seed)
    n = fbm(seed, 64)
    shade = {}
    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w):
            row = y // 4
            off = 4 if row % 2 else 0
            bx, by = (x + off) % 8, y % 4
            if by == 3 or bx == 7:
                cv.px(x, y, P.MORTAR.at(0.4 + (n(x, y) - 0.5) * 0.5, x, y), 0.05)
                continue
            key = (row, (x + off) // 8)
            if key not in shade:
                shade[key] = rng.uniform(-0.12, 0.12) - (0.18 if rng.random() < 0.08 else 0)
            v = 0.5 + shade[key] + (n(x, y) - 0.5) * 0.22
            if by == 0:
                v += 0.1
            if damp:
                v -= clamp((y - (y0 + h - 18)) / 18.0) * 0.3          # rising damp, street dirt
            cv.px(x, y, ramp.at(v, x, y), 0.85)


def _stone(cv, x, y, w, h, seed):
    bevel_box(cv, x, y, w, h, P.PEBBLEDASH, seed=seed, base=0.45, noise=0.2, edge=0.18, height=0.9)


def window(cv, x, y, w, h, style, seed=1):
    """A sash window: frame, glass, glazing bars. style: dark | curtain |
    boarded | broken | blind. Lintel above and sill below are added too."""
    rng = random.Random(seed)
    _stone(cv, x - 3, y - 5, w + 6, 5, seed)                   # lintel
    _stone(cv, x - 2, y + h, w + 4, 3, seed + 1)               # sill
    for yy in range(y + h + 3, min(y + h + 16, cv.h)):         # damp streak under the sill
        for xx in range(x + 2, x + w - 2):
            if bayer(xx, yy) < 0.1 - (yy - y - h) * 0.01:
                cv.darken(xx, yy, 0.8)
    cv.rect(x, y, w, h, P.UPVC[1], 0.8)                        # frame
    gx, gy, gw, gh = x + 2, y + 2, w - 4, h - 4
    for yy in range(gy, gy + gh):
        for xx in range(gx, gx + gw):
            v = 0.35 + (0.35 if (xx - gx) + (yy - gy) * 0.6 < 4 else 0) + bayer(xx, yy) * 0.2
            cv.px(xx, yy, P.WINDOW_DARK.at(v, xx, yy), 0.25)
    if style == "curtain":
        for yy in range(gy, gy + gh):
            for side in (0, 1):
                cw = int(gw * 0.28 + (yy - gy) * 0.08)
                for k in range(min(cw, gw // 2)):
                    xx = gx + k if side == 0 else gx + gw - 1 - k
                    cv.px(xx, yy, P.FABRIC.at(0.3 + (0.2 if k % 3 == 0 else 0), xx, yy), 0.5)
    if style == "blind":
        for yy in range(gy, gy + int(gh * 0.6)):
            for xx in range(gx, gx + gw):
                cv.px(xx, yy, P.PAPER.at(0.1 if yy % 2 else 0.3, xx, yy) if yy % 2 == 0 else P.FABRIC[1], 0.5)
    mid = gy + gh // 2
    cv.rect(x, mid - 1, w, 2, P.UPVC[2], 0.85)                 # meeting rail
    if gw > 26:
        cv.rect(gx + gw // 2 - 1, gy, 2, gh, P.UPVC[0], 0.8)   # mullion
    if style == "boarded":
        for i in range(3):
            by = gy - 2 + i * (gh // 3 + 1)
            tilt = rng.choice((-1, 0, 1))
            for xx in range(x - 3, x + w + 3):
                yy = by + ((xx - x) * tilt) // max(1, w // 2)
                for t in range(4):
                    cv.px(xx, yy + t, P.FENCE_WOOD.at(0.55 - t * 0.12 + (0.1 if xx % 9 == 0 else 0), xx, yy + t), 0.9)
            cv.px(x - 1, by + 1, P.UPVC[3], 1.0)                   # a nail head
    if style == "broken":
        cx, cy = gx + gw // 3, gy + gh // 3
        for yy in range(gy, gy + gh):
            for xx in range(gx, gx + gw):
                d = abs(xx - cx) + abs(yy - cy) * 1.3 + rng.random() * 5
                if d < 9:
                    cv.px(xx, yy, (2, 2, 3), 0.0)              # the hole: black
                elif d < 10.5:
                    cv.px(xx, yy, P.WINDOW_DARK[3], 0.4)       # glass edge


def facade(name, door_col, styles, number, seed):
    """A two storey terrace front. styles: [gf_bay, gf_right, ff_left, ff_mid, ff_right]."""
    W, H = FACADE_W, FACADE_H
    cv = Canvas(W, H)
    rng = random.Random(seed)
    # Roof: ridge, slates, gutter. Faces the sky: darker as it goes up.
    n = fbm(seed + 3, 32)
    for y in range(10, 56):
        for x in range(W):
            if y < 14:
                col = P.SLATE.at(0.15 + (0.3 if y == 10 else 0), x, y)   # ridge tiles
                cv.px(x, y, col, 0.9)
                continue
            row = (y - 14) // 5
            off = 3 if row % 2 else 0
            v = 0.3 + (y - 14) * 0.006 + (n(x, y) - 0.5) * 0.25
            h = 0.75
            if (y - 14) % 5 == 4 or (x + off) % 7 == 0:
                v -= 0.18
                h = 0.4
            if (y - 14) % 5 == 0:
                v += 0.08
            cv.px(x, y, P.SLATE.at(v, x, y), h)
    for x in range(W):
        cv.px(x, 53, P.SLATE[0], 0.3)
        cv.px(x, 54, P.LAMP_METAL[1], 0.6)                    # gutter
        cv.px(x, 55, P.LAMP_METAL[0], 0.5)
    # Chimney stack on the left party wall, two pots.
    _bricks(cv, 0, 0, 18, 12, seed + 5, damp=False)
    cv.rect(0, 0, 18, 2, P.PEBBLEDASH[1], 0.95)
    for px_ in (3, 11):
        cv.rect(px_, 0, 4, 2, P.BRICK_DARK[2], 0.9)
    # Brick, both floors.
    _bricks(cv, 0, 56, W, H - 56, seed)
    # Party wall lines: where this house meets the next.
    for y in range(56, H):
        cv.darken(0, y, 0.6)
        cv.darken(W - 1, y, 0.75)
    # A string course between the floors.
    for x in range(W):
        cv.px(x, 133, P.BRICK_DARK[1], 0.5)
        cv.px(x, 134, P.BRICK[3], 0.9)
    # First floor windows.
    window(cv, 22, 76, 26, 36, styles[2], seed + 10)
    window(cv, 80, 70, 48, 46, styles[3], seed + 11)
    window(cv, 160, 70, 42, 46, styles[4], seed + 12)
    # Ground floor: the door in its recess, a bay, a window.
    cv.rect(18, 150, 34, 66, (4, 4, 5), 0.0)                   # the recess: deep shadow
    _stone(cv, 16, 146, 38, 5, seed + 20)                      # lintel over the porch
    for y in range(151, 212):
        cv.px(18, y, P.BRICK_DARK[0], 0.4)
        cv.px(51, y, P.BRICK_DARK[1], 0.5)
    cv.rect(24, 154, 22, 5, P.WINDOW_DARK[2], 0.3)             # fanlight
    cv.rect(24, 153, 22, 1, P.UPVC[1], 0.8)
    door = door_col
    bevel_box(cv, 24, 160, 22, 52, door, seed=seed + 21, base=0.5, edge=0.15, height=0.75)
    for (px_, py_) in ((27, 164), (36, 164), (27, 188), (36, 188)):
        cv.rect(px_, py_, 7, 20, door[1], 0.55)                # panels
        cv.rect(px_, py_, 7, 1, door[3], 0.9)
    cv.rect(31, 184, 8, 2, P.CHROME[1], 0.95)                  # letterbox
    cv.px(42, 186, P.CHROME[2], 1.0)                           # handle
    _digits(cv, 30, 156, str(number))
    cv.rect(20, 212, 30, 4, P.PEBBLEDASH[2], 0.9)              # the step
    cv.rect(20, 212, 30, 1, P.PEBBLEDASH[3], 0.95)
    # Bay window: slate hat, three lights.
    for y in range(142, 150):
        for x in range(64 + (149 - y), 146 - (149 - y)):
            cv.px(x, y, P.SLATE.at(0.4 + (149 - y) * 0.03, x, y), 0.8)
    cv.rect(66, 150, 78, 50, P.UPVC[0], 0.6)
    window(cv, 68, 153, 24, 44, styles[0], seed + 30)
    window(cv, 93, 153, 24, 44, styles[0], seed + 31)
    window(cv, 118, 153, 24, 44, styles[0], seed + 32)
    _bricks(cv, 66, 200, 78, 16, seed + 33)
    window(cv, 162, 156, 38, 40, styles[1], seed + 13)
    # Downpipe on the right party wall.
    for y in range(55, H):
        cv.px(W - 5, y, P.LAMP_METAL[2], 0.9)
        cv.px(W - 4, y, P.LAMP_METAL[1], 0.8)
        if y % 30 == 0:
            cv.rect(W - 6, y, 4, 2, P.LAMP_METAL[3], 0.95)
    # Grime at street level.
    for y in range(H - 8, H):
        for x in range(W):
            if bayer(x, y) < (y - H + 8) * 0.08:
                cv.darken(x, y, 0.8)
    save(cv, "street/" + name)


DIGITS = {
    "0": ["111", "101", "101", "101", "111"], "1": ["010", "110", "010", "010", "111"],
    "2": ["111", "001", "111", "100", "111"], "4": ["101", "101", "111", "001", "001"],
    "6": ["111", "100", "111", "101", "111"], "8": ["111", "101", "111", "101", "111"],
    "3": ["111", "001", "111", "001", "111"], "5": ["111", "100", "111", "001", "111"],
    "7": ["111", "001", "010", "010", "010"], "9": ["111", "101", "111", "001", "111"],
}


def _digits(cv, x, y, s):
    for i, ch in enumerate(s):
        for r, line in enumerate(DIGITS.get(ch, DIGITS["0"])):
            for c, bit in enumerate(line):
                if bit == "1":
                    cv.px(x + i * 4 + c, y + r, P.PAPER[0], 0.9)


# ------------------------------------------------------------- streetlight
def streetlight():
    """A 1970s concrete column, swan neck, sodium lantern. 40x140, the base
    at the bottom centre-left (x 10)."""
    W, H = 40, 140
    cv = Canvas(W, H)
    for y in range(26, H):
        for x in range(8, 13):
            v = [0.15, 0.35, 0.5, 0.62, 0.45][x - 8] + (0.05 if y % 23 == 0 else 0)
            cv.px(x, y, P.LAMP_METAL.at(v, x, y), 0.9 if 9 <= x <= 11 else 0.6)
    bevel_box(cv, 6, H - 12, 9, 12, P.LAMP_METAL, seed=4, base=0.35, height=0.9)
    cv.rect(9, H - 34, 3, 8, P.LAMP_METAL[1], 0.5)             # access door
    cv.px(10, H - 31, P.LAMP_METAL[3], 0.9)
    # Swan neck: a curve from the top of the column out to the lantern.
    pts = []
    for i in range(24):
        t = i / 23.0
        pts.append((10 + t * 20, 26 - 12 * (1 - (1 - t) ** 2)))
    for (x, y) in pts:
        cv.px(int(round(x)), int(round(y)), P.LAMP_METAL[3], 0.9)
        cv.px(int(round(x)), int(round(y)) + 1, P.LAMP_METAL[1], 0.7)
    # Lantern: a shallow bowl, lens underneath.
    cv.rect(26, 13, 12, 3, P.LAMP_METAL[2], 0.95)
    cv.rect(27, 16, 10, 2, P.LAMP_METAL[1], 0.8)
    cv.rect(28, 18, 8, 1, P.SODIUM[1], 0.9)                    # (the bright lens is a game overlay)
    # A strip of council sticker / a bent number plate.
    cv.rect(9, 70, 3, 4, P.PAPER[0], 0.9)
    save(cv, "street/streetlight")


# --------------------------------------------------------------------- cars
def car(name, paint, length, seed, smashed=False):
    """A parked car, side on, facing right. length 84 (hatch) or 98 (saloon)."""
    W, H = length + 4, 38
    cv = Canvas(W, H)
    rng = random.Random(seed)
    n = fbm(seed, 32)
    floor = H - 2
    body_top, body_bot = 18, floor - 6
    roof_x0, roof_x1 = int(length * 0.24), int(length * (0.70 if length < 90 else 0.66))
    # Body: lower panel with a shoulder line, slightly lit from above.
    for y in range(body_top, body_bot):
        for x in range(2, length + 2):
            nose = x > length - 6 and y < body_top + (x - (length - 6))
            tail = x < 6 and y < body_top + (6 - x) // 2
            if nose or tail:
                continue
            v = 0.55 - (y - body_top) * 0.025 + (n(x, y) - 0.5) * 0.1
            if y == body_top:
                v = 0.85
            if y == body_top + 6:
                v -= 0.2                                         # crease
            cv.px(x, y, paint.at(v, x, y), 0.8)
    # Cabin: pillars and glass, tapering roof.
    for y in range(6, body_top):
        k = (body_top - y) / (body_top - 6)
        xa = int(roof_x0 - 8 * (1 - k) - 4)
        xb = int(roof_x1 + 10 * (1 - k))
        for x in range(xa, xb):
            edge = x <= xa + 1 or x >= xb - 2 or y <= 7
            pillar = abs(x - (roof_x0 + roof_x1) // 2) < 2
            if edge or pillar:
                cv.px(x, y, paint.at(0.7 if y <= 7 else 0.45, x, y), 0.85)
            else:
                v = 0.3 + (0.45 if (x - xa) - (y - 6) * 1.2 < 5 else 0) + bayer(x, y) * 0.15
                cv.px(x, y, P.CAR_GLASS.at(v, x, y), 0.3)
    if smashed:
        cx = roof_x0 + 6
        for y in range(9, body_top - 1):
            for x in range(cx - 6, cx + 6):
                if abs(x - cx) + abs(y - 12) + rng.random() * 3 < 6:
                    cv.px(x, y, (2, 2, 3), 0.0)
    # Lights: dead headlight, dark-red tail light (red stays red).
    cv.rect(length - 2, body_top + 2, 3, 3, P.UPVC[2], 0.9)
    cv.rect(2, body_top + 1, 2, 4, P.RED[0], 0.9)
    # Bumpers, sill, door seams, handles.
    cv.rect(1, body_bot - 3, 6, 3, P.TYRE[1], 0.6)
    cv.rect(length - 4, body_bot - 3, 6, 3, P.TYRE[1], 0.6)
    for x in range(2, length + 2):
        cv.px(x, body_bot - 1, paint[0], 0.5)
    for sx in (roof_x0 - 2, (roof_x0 + roof_x1) // 2):
        for y in range(body_top + 1, body_bot - 1):
            cv.px(sx, y, paint[0], 0.4)
        cv.rect(sx + 4, body_top + 4, 3, 1, P.CHROME[1], 0.95)
    # Wheels in dark arches.
    for wx in (int(length * 0.2), int(length * 0.8)):
        for y in range(body_bot - 8, floor + 1):
            for x in range(wx - 8, wx + 9):
                d = ((x - wx) ** 2 + (y - (floor - 5)) ** 2) ** 0.5
                if d < 8.5 and y < body_bot:
                    cv.px(x, y, (3, 3, 4), 0.1)                    # arch
                if d < 6:
                    col = P.TYRE.at(0.5 - d * 0.05, x, y)
                    if d < 3:
                        col = P.CHROME.at(0.4 - d * 0.1, x, y)     # hub
                    cv.px(x, y, col, 0.7 if d < 3 else 0.55)
    # Grime along the bottom, a scrape.
    for x in range(4, length):
        if rng.random() < 0.3:
            cv.darken(x, body_bot - 2, 0.7)
    save(cv, "street/" + name)


def bins():
    """Two council wheelie bins, 32x24 (lids, wheels, a sticker)."""
    cv = Canvas(32, 24)
    for i, x0 in enumerate((1, 17)):
        bevel_box(cv, x0, 4, 14, 18, P.BIN, seed=40 + i, base=0.45, edge=0.15, height=0.8)
        cv.rect(x0 - 1, 2, 16, 3, P.BIN[3], 0.95)                  # lid
        cv.rect(x0 - 1, 4, 16, 1, P.BIN[0], 0.4)
        cv.rect(x0 + 3, 10, 6, 4, P.PAPER[0], 0.85)                # the council sticker
        cv.rect(x0 + 10, 20, 4, 4, P.TYRE[1], 0.6)                 # wheel
    save(cv, "street/bins")


def barrier():
    """The end of the road: concrete blocks, a run of fence panels, a
    hand-painted sign. 120x64. The line's materials."""
    W, H = 120, 64
    cv = Canvas(W, H)
    n = fbm(77, 32)
    # Fence panels behind (chain-link on posts).
    for x in range(W):
        for y in range(4, H - 14):
            post = x % 40 in (0, 1)
            if post:
                cv.px(x, y, P.STEEL.at(0.5 if x % 40 == 1 else 0.3, x, y), 0.9)
            elif (x + y) % 6 == 0 or (x - y) % 6 == 0:
                cv.px(x, y, P.CHAINLINK.at(0.4 + (n(x, y) - 0.5) * 0.3, x, y), 0.6)
    for x in range(W):
        cv.px(x, 4, P.STEEL[3], 0.9)
    # Concrete blocks in front.
    for i, x0 in enumerate(range(0, W, 30)):
        bevel_box(cv, x0 + 1, H - 22, 28, 22, P.BARRIER, seed=80 + i, base=0.45, noise=0.25, height=0.9)
        for y in range(H - 22, H):                                 # chipped top edge
            if n(x0, y) > 0.6:
                cv.darken(x0 + 2, y, 0.6)
    # A red stencil stripe on the middle block: property of the line.
    cv.rect(36, H - 14, 18, 3, P.RED[1], 0.9)
    save(cv, "street/barrier")


# ---------------------------------------------------------------- sky + far
def sky():
    """Overcast urban night: sodium glow low down, cloud bands. 320x220,
    stretched in game (it's soft anyway)."""
    W, H = 320, 220
    cv = Canvas(W, H)
    n = fbm(5, 320)
    n2 = fbm(6, 160)
    for y in range(H):
        for x in range(W):
            k = y / (H - 1)
            v = 0.08 + k * 0.85
            c = P.NIGHT_SKY.at(v, x, y, dither=0.9)
            cl = n(x * 0.7, y * 2.2) * 0.7 + n2(x * 1.4, y * 3) * 0.3
            if cl > 0.52:
                c = P.CLOUD.at(clamp((cl - 0.52) * 3.0) * (0.4 + k * 0.6), x, y)
            if k > 0.75:                                           # light pollution, warm-grey
                c = mix(c, (30, 27, 26), (k - 0.75) * 1.6 * 0.5)
            cv.px(x, y, c, 0.5)
    save(cv, "street/sky")


def skyline():
    """Far rooftops: chimneys, aerials, a tower block with a few lit flats,
    bare trees. 640x120, tiles sideways."""
    W, H = 640, 120
    cv = Canvas(W, H)
    rng = random.Random(9)
    top = [H] * W
    x = 0
    while x < W:                                                   # terrace roofs, stepped
        w = rng.randint(50, 110)
        y = rng.randint(70, 86)
        for xx in range(x, min(W, x + w)):
            top[xx] = min(top[xx], y)
        for cx in range(x + 8, x + w - 4, rng.randint(26, 40)):    # chimneys + pots
            for xx in range(cx, min(W, cx + 6)):
                top[xx] = min(top[xx], y - 9)
        if rng.random() < 0.6:                                     # an aerial
            ax = x + rng.randint(4, max(5, w - 4))
            for yy in range(y - 18, y):
                if 0 <= ax < W:
                    top[ax] = min(top[ax], yy)
        x += w
    # The tower block.
    tx = 380
    for xx in range(tx, tx + 46):
        top[xx] = min(top[xx], 8)
    for xx in range(tx + 18, tx + 24):
        top[xx] = min(top[xx], 2)
    # Bare trees.
    for cx in (90, 250, 540):
        for i in range(60):
            a = rng.uniform(-1.2, 1.2)
            r = rng.uniform(4, 22)
            px_, py_ = int(cx + r * a), int(64 - r * 0.9 + rng.uniform(-3, 3))
            if 0 <= px_ < W:
                top[px_] = min(top[px_], py_)
    for x in range(W):
        for y in range(top[x], H):
            cv.px(x, y, P.SKYLINE.at(0.3 + (y - top[x]) * 0.004, x, y), 0.4)
    # Lit flats in the tower: a handful, uneven, dim.
    for fy in range(14, 90, 6):
        for fx in range(tx + 4, tx + 42, 7):
            r = rng.random()
            if r < 0.07:
                cv.rect(fx, fy, 3, 2, P.WINDOW_LIT[0], 0.3)
            elif r < 0.11:
                cv.rect(fx, fy, 3, 2, P.WINDOW_TV[0], 0.3)
    cv.px(tx + 21, 1, P.RED[2], 0.9)                               # the aircraft light on top
    save(cv, "street/skyline")


def build():
    ground()
    facade("facade_a", P.DOOR_PAINT[0], ["curtain", "dark", "dark", "curtain", "blind"], 10, 100)
    facade("facade_b", P.DOOR_PAINT[1], ["boarded", "boarded", "dark", "broken", "boarded"], 12, 200)
    facade("facade_c", P.DOOR_PAINT[2], ["curtain", "blind", "dark", "curtain", "dark"], 14, 300)
    facade("facade_d", P.DOOR_PAINT[1], ["dark", "curtain", "blind", "dark", "dark"], 6, 400)
    facade("facade_e", P.DOOR_PAINT[0], ["blind", "dark", "curtain", "dark", "broken"], 8, 500)
    facade("facade_f", P.DOOR_PAINT[2], ["dark", "dark", "dark", "blind", "curtain"], 16, 600)
    facade("facade_g", P.DOOR_PAINT[1], ["curtain", "broken", "dark", "dark", "dark"], 18, 700)
    facade("facade_h", P.DOOR_PAINT[2], ["blind", "dark", "dark", "curtain", "dark"], 2, 800)
    facade("facade_i", P.DOOR_PAINT[0], ["dark", "curtain", "broken", "dark", "blind"], 4, 900)
    facade("facade_j", P.DOOR_PAINT[1], ["boarded", "boarded", "dark", "dark", "boarded"], 20, 1000)
    facade("facade_k", P.DOOR_PAINT[2], ["curtain", "dark", "blind", "dark", "dark"], 22, 1100)
    facade("facade_l", P.DOOR_PAINT[0], ["dark", "blind", "dark", "broken", "curtain"], 24, 1200)
    facade("facade_m", P.DOOR_PAINT[1], ["dark", "dark", "curtain", "dark", "dark"], 26, 1300)
    # Hazel Road's far end (chapter one): 28 to 32, nearest the evacuation point.
    facade("facade_n", P.DOOR_PAINT[2], ["dark", "blind", "dark", "dark", "broken"], 28, 1400)
    facade("facade_o", P.DOOR_PAINT[0], ["curtain", "dark", "dark", "curtain", "dark"], 30, 1500)
    facade("facade_p", P.DOOR_PAINT[1], ["boarded", "dark", "broken", "dark", "boarded"], 32, 1600)
    streetlight()
    car("car_hatch", P.CAR_PAINT[0], 84, 50)
    car("car_saloon", P.CAR_PAINT[1], 98, 51, smashed=True)
    bins()
    barrier()
    sky()
    skyline()
