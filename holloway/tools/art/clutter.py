"""Street clutter: things left out on Hazel Road. Most of it you can hide
behind. It all stands at the kerb, nearer the camera than the pavement you
walk on, so you pass behind it and it covers you when you crouch.

  clutter/bin_bags     26x12  a heap of black bags
  clutter/sofa         56x26  a dumped three-seater, one cushion gone (hide)
  clutter/armchair     28x24  its matching chair
  clutter/mattress     30x56  a stained mattress leaning on a lamp post (hide)
  clutter/wardrobe     32x62  a dumped wardrobe, one door ajar (hide inside)
  clutter/bus_stop     84x70  flag, shelter, smashed glass, the ad panel (hide behind it)
  clutter/police_tape  96x14  one sagging span of police tape
  clutter/tape_cross   26x40  tape crossed over a doorway
  clutter/police_sign  18x26  a police A-board
  clutter/litter       8 frames of 12x6: can, crisps, newspaper, box, bottle, bag, trainer, rubbish
"""
import random

from .core import Canvas, fbm, bayer, bevel_box, save
from . import palette as P


def _blob(cv, cx, cy, rx, ry, ramp, n, base=0.45, light=0.25, height=0.8):
    """A soft lumpy oval lit from the top-left (bags, cushions)."""
    for y in range(cy - ry, cy + ry + 1):
        for x in range(cx - rx, cx + rx + 1):
            dx, dy = (x - cx) / max(1, rx), (y - cy) / max(1, ry)
            d = dx * dx + dy * dy + (n(x, y) - 0.5) * 0.35
            if d <= 1.0:
                v = base + (-dx * 0.3 - dy * 0.7) * light + (n(x * 2, y * 2) - 0.5) * 0.2
                cv.px(x, y, ramp.at(v, x, y), height * (1.0 - d * 0.5))


def bin_bags():
    cv = Canvas(26, 12)
    n = fbm(61, 16)
    for cx, cy, rx, ry in ((6, 7, 6, 4), (18, 7, 7, 4), (12, 4, 5, 3)):
        _blob(cv, cx, cy, rx, ry, P.BIN_BAG, n, base=0.4, light=0.5)
    for x, y in ((12, 0), (11, 1), (13, 1), (20, 2), (19, 3)):    # tied necks
        cv.px(x, y, P.BIN_BAG[2], 0.9)
    for x, y in ((4, 4), (15, 3), (21, 5)):                          # the plastic shine
        cv.px(x, y, P.BIN_BAG[3], 1.0)
    save(cv, "clutter/bin_bags")


def _sofa(cv, w, h, cushions, seed, missing=-1):
    n = fbm(seed, 16)
    arm = 7
    for y in range(0, h - 12):                                       # backrest
        for x in range(4, w - 4):
            if y == 0 and (x < 6 or x > w - 7):
                continue
            v = 0.5 - y * 0.012 + (n(x, y) - 0.5) * 0.25 + (0.18 if y == 0 else 0)
            cv.px(x, y, P.SOFA.at(v, x, y), 0.75 + (0.15 if y < 3 else 0))
    seat_y = h - 14
    cw = (w - 2 * arm) // cushions
    for c in range(cushions):                                        # seat cushions
        x0 = arm + c * cw
        if c == missing:
            cv.rect(x0, seat_y, cw, 6, P.SOFA[0], 0.3)               # the frame, a gap
            cv.rect(x0 + 2, seat_y + 2, cw - 4, 1, P.MATTRESS[1], 0.4)  # webbing / foam
            continue
        bevel_box(cv, x0, seat_y, cw - 1, 6, P.SOFA, seed=seed + c, base=0.6, edge=0.2, height=0.85)
    for x0 in (0, w - arm):                                          # armrests
        bevel_box(cv, x0, seat_y - 6, arm, 16, P.SOFA, seed=seed + 9, base=0.55, edge=0.25, height=0.9)
    cv.rect(2, h - 8, w - 4, 5, P.SOFA[0], 0.5)                       # skirt
    for x0 in (3, w - 6):
        cv.rect(x0, h - 3, 3, 3, P.WOOD_FURN[1], 0.6)                 # feet
    rng = random.Random(seed)
    for _ in range(3):                                               # stains
        sx, sy = rng.randrange(8, w - 8), rng.randrange(2, h - 12)
        for dx in range(-2, 3):
            for dy in range(-1, 2):
                if bayer(sx + dx, sy + dy) < 0.2:
                    cv.px(sx + dx, sy + dy, P.STAIN[0], 0.7)


def sofa():
    cv = Canvas(56, 26)
    _sofa(cv, 56, 26, 3, 70, missing=1)
    save(cv, "clutter/sofa")


def armchair():
    cv = Canvas(28, 24)
    _sofa(cv, 28, 24, 1, 74)
    save(cv, "clutter/armchair")


def mattress():
    """On its edge, leaning left onto a lamp post: the top sits 4 px left."""
    W, H = 30, 56
    cv = Canvas(W, H)
    n = fbm(81, 32)
    for y in range(H):
        lean = int((H - y) * 4 / H)
        for x in range(26):
            xx = x + 4 - lean
            v = 0.55 + (n(x, y) - 0.5) * 0.3 - (0.15 if x > 22 else 0) + (0.15 if x < 2 else 0)
            hgt = 0.8
            if (x % 7 == 3 and y % 9 == 4):                         # quilting buttons
                v, hgt = 0.15, 0.4
            elif x in (0, 25) or y in (0, H - 1):
                v -= 0.2                                             # the piped edge
            cv.px(xx, y, P.MATTRESS.at(v, x, y), hgt)
    for y in range(18, 40):                                          # the big damp stain
        for x in range(6, 20):
            d = ((x - 13) / 7.0) ** 2 + ((y - 29) / 11.0) ** 2 + (n(x * 3, y * 3) - 0.5) * 0.5
            if d < 1.0:
                lean = int((H - y) * 4 / H)
                cv.px(x + 4 - lean, y, P.STAIN.at(0.6 - d * 0.5, x, y), 0.7)
    save(cv, "clutter/mattress")


def wardrobe():
    W, H = 32, 62
    cv = Canvas(W, H)
    bevel_box(cv, 0, 0, W, 4, P.WOOD_FURN, seed=90, base=0.6, edge=0.25, height=0.95)   # cornice
    bevel_box(cv, 1, 4, 30, 54, P.WOOD_FURN, seed=91, base=0.45, edge=0.1, height=0.8)
    bevel_box(cv, 3, 6, 12, 50, P.WOOD_FURN, seed=92, base=0.5, edge=0.18, height=0.85)  # left door
    bevel_box(cv, 18, 6, 11, 50, P.WOOD_FURN, seed=93, base=0.55, edge=0.18, height=0.9)  # right door, ajar
    cv.rect(15, 6, 3, 50, (4, 4, 5), 0.1)                            # the dark gap: open
    cv.px(13, 30, P.CHROME[1], 1.0)
    cv.px(13, 31, P.CHROME[0], 1.0)
    cv.px(19, 30, P.CHROME[1], 1.0)
    cv.rect(0, H - 4, W, 4, P.WOOD_FURN[0], 0.6)                       # plinth
    cv.rect(4, 12, 8, 1, P.STAIN[0], 0.7)                              # a scuff, tape residue
    save(cv, "clutter/wardrobe")


def bus_stop():
    """A bus stop flag, then the shelter: roof, posts, glass (mostly see-through:
    streaks only, one pane smashed), a bench, the timetable, and the ad panel
    at the right (its glow is a WindowLight in the game)."""
    W, H = 84, 70
    cv = Canvas(W, H)
    rng = random.Random(95)
    for y in range(8, H):                                            # the flag pole
        cv.px(2, y, P.LAMP_METAL[3], 0.9)
        cv.px(3, y, P.LAMP_METAL[1], 0.6)
    bevel_box(cv, 0, 0, 11, 10, P.TAPE_WHITE, seed=96, base=0.5, edge=0.2, height=0.95)
    cv.rect(3, 3, 5, 3, P.STEEL[1], 0.6)                              # a bus, in grey
    cv.px(3, 6, P.STEEL[0], 0.6)
    cv.px(7, 6, P.STEEL[0], 0.6)
    x0, x1 = 14, W - 1
    for x in range(x0 - 1, x1 + 1):                                  # roof
        for y in range(5, 9):
            cv.px(x, y, P.STEEL.at(0.65 - (y - 5) * 0.12, x, y), 0.95)
    for px_ in (x0, x0 + 1, x1 - 1, x1):                             # end posts
        for y in range(9, H):
            cv.px(px_, y, P.STEEL.at(0.5 if px_ in (x0, x1 - 1) else 0.3, px_, y), 0.9)
    for y in (10, 38, H - 3):                                        # glass frame rails
        for x in range(x0, 58):
            cv.px(x, y, P.STEEL[2], 0.85)
    for mx in (34, 57):                                              # mullions
        for y in range(9, H):
            cv.px(mx, y, P.STEEL[1], 0.8)
    for gx0, gx1 in ((x0 + 2, 34), (35, 57)):                         # streaks on the glass
        for k in range(3):
            sx, sy = rng.randrange(gx0, gx1 - 6), rng.randrange(12, 34)
            for t in range(5):
                cv.px(sx + t, sy + t, P.CAR_GLASS[3], 0.95)
    for k in range(12):                                              # pane 2 smashed: shards at the rails
        x = rng.randrange(36, 56)
        for y in range(39, 39 + rng.randrange(1, 4)):
            cv.px(x, y, P.CAR_GLASS[2], 0.95)
    for x in range(18, 56):                                          # bench
        cv.px(x, 48, P.STEEL[3], 0.9)
        cv.px(x, 49, P.STEEL[1], 0.7)
    for lx in (20, 53):
        for y in range(50, H - 3):
            cv.px(lx, y, P.STEEL[1], 0.7)
    bevel_box(cv, x0 + 3, 24, 8, 10, P.TAPE_WHITE, seed=97, base=0.25, edge=0.1, height=0.85)  # timetable
    # The ad panel: a steel frame round a poster nobody will change again.
    bevel_box(cv, 59, 10, 22, 52, P.STEEL, seed=98, base=0.45, edge=0.2, height=0.95)
    n = fbm(99, 32)
    for y in range(13, 59):
        for x in range(62, 78):
            v = 0.45 + (n(x, y) - 0.5) * 0.4 + (0.25 if 20 < y < 34 and 64 < x < 76 else 0)
            cv.px(x, y, P.POSTER.at(v, x, y), 0.7)
    cv.rect(64, 44, 12, 2, P.POSTER[3], 0.75)                         # a slogan
    cv.rect(64, 48, 8, 1, P.POSTER[2], 0.75)
    for y in range(62, H):
        cv.px(62, y, P.STEEL[1], 0.7)
        cv.px(77, y, P.STEEL[1], 0.7)
    save(cv, "clutter/bus_stop")


def _tape_px(cv, x, y, k):
    """One column of tape, 2 px deep, striped blue / white along its length."""
    ramp = P.TAPE_BLUE if (k // 5) % 2 == 0 else P.TAPE_WHITE
    cv.px(x, y, ramp[1], 0.95)
    cv.px(x, y + 1, ramp[0], 0.7)


def police_tape():
    W, H = 96, 14
    cv = Canvas(W, H)
    for x in range(W):
        t = (x - W / 2) / (W / 2)
        y = int(round(1 + 9 * (1 - t * t)))
        _tape_px(cv, x, y, x)
    save(cv, "clutter/police_tape")


def tape_cross():
    W, H = 26, 40
    cv = Canvas(W, H)
    for k in range(W):
        _tape_px(cv, k, 6 + int(k * 1.2), k)
        _tape_px(cv, W - 1 - k, 4 + int(k * 1.3), k + 2)
    for k in range(6):                                               # a torn end hanging
        _tape_px(cv, 2, 36 - k, k)
    save(cv, "clutter/tape_cross")


def police_sign():
    W, H = 18, 26
    cv = Canvas(W, H)
    for y in range(H):                                               # A-frame legs
        cv.px(1 + y // 8, y, P.STEEL[1], 0.7)
        cv.px(16 - y // 8, y, P.STEEL[1], 0.7)
    bevel_box(cv, 2, 0, 14, 16, P.TAPE_BLUE, seed=101, base=0.5, edge=0.25, height=0.95)
    cv.rect(4, 3, 10, 2, P.TAPE_WHITE[1], 0.95)                       # POLICE
    cv.rect(4, 7, 10, 1, P.TAPE_WHITE[0], 0.9)                        # road closed
    cv.rect(4, 10, 7, 1, P.TAPE_WHITE[0], 0.9)
    save(cv, "clutter/police_sign")


def litter():
    FW, FH, N = 12, 6, 8
    cv = Canvas(FW * N, FH)

    def f(i, x, y, col, h=0.6):
        cv.px(i * FW + x, y, col, h)
    for x in range(3, 8):                                            # 0 a crushed can
        f(0, x, 4, P.CHROME[1] if x != 5 else P.CHROME[2])
        f(0, x, 5, P.CHROME[0])
    f(0, 4, 3, P.CHROME[2])
    for x in range(2, 9):                                            # 1 a crisp packet
        for y in range(3, 6):
            f(1, x, y, P.CHROME[0] if (x + y) % 3 else P.CHROME[1])
    for x in range(1, 11):                                           # 2 a newspaper sheet
        f(2, x, 5, P.PAPER[0])
        if x % 3:
            f(2, x, 4, P.PAPER[1] if x < 7 else P.PAPER[0])
    for x in range(3, 9):                                            # 3 a takeaway box
        for y in range(2, 6):
            f(3, x, y, P.TAPE_WHITE[0] if y > 2 else P.TAPE_WHITE[1])
    for x in range(2, 10):                                           # 4 a bottle, on its side
        f(4, x, 4, (28, 44, 34) if x < 8 else (44, 64, 50))
        f(4, x, 5, (16, 26, 20))
    for x in range(2, 10):                                           # 5 a plastic bag, snagged
        for y in range(1 + abs(x - 6) // 2, 6):
            f(5, x, y, P.MATTRESS[2] if (x * y) % 5 else P.MATTRESS[1])
    for x in range(2, 10):                                           # 6 one trainer
        f(6, x, 5, P.TRAINERS[1])
        if x > 3:
            f(6, x, 4, P.TRAINERS[0])
    f(6, 4, 3, P.TRAINERS[0])
    rng = random.Random(7)                                           # 7 a clump of rubbish
    for _ in range(14):
        x, y = rng.randrange(2, 10), rng.randrange(3, 6)
        f(7, x, y, rng.choice([P.PAPER[0], P.BIN_BAG[2], P.SOFA[1], P.CHROME[0]]))
    save(cv, "clutter/litter")


def build():
    bin_bags()
    sofa()
    armchair()
    mattress()
    wardrobe()
    bus_stop()
    police_tape()
    tape_cross()
    police_sign()
    litter()
