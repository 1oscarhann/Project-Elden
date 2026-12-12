"""The evacuation jam on the bypass (chapter two): the cars people left with
the doors open, a burnt-out one, the crossroads' looted van, what got
dropped, the fire, and the paint on the walls.

  jam/estate     estate car, the driver's door open                  (+ .json)
  jam/hatch      hatchback, the tailgate up, a case spilling out      (+ .json)
  jam/mpv        people carrier, the sliding door open, a child seat  (+ .json)
  jam/saloon     saloon, both near doors open                         (+ .json)
  jam/van        the looted van: back doors open, the crossroads' mark (+ .json)
  jam/burnt      a burnt-out saloon on its rims (the fire sits on it) (+ .json)
  jam/fire       8 frames of 40x56: flames (drawn unshaded in game)
  jam/smoke      8 frames of 48x80: smoke, lit only by what's under it
  jam/strewn     8 frames of 24x12: a case, a holdall, a coat, a teddy, bottles,
                 a sleeping bag, a child's shoe, papers
  jam/stencils   6 frames of 96x28: the line's paint on walls. Orders and marks, no
                 names (names live in data/names.json, never in the art)
  jam/mark       2 frames of 40x40: the crossroads' mark (a circle, a cross through it
                 like two roads), pale paint and dark
  jam/tracks     128x12, tiling: the floodlight truck's tyre tracks in mud

Cars are drawn side on, facing RIGHT, on a 58 px tall canvas with the floor
on the bottom row. Each writes art/jam/<name>.json, so the game never
hardcodes a pixel (scenes/world/jam_car.gd):
  {"size": [w, h],     the sprite; the node is at the bottom centre
   "head": [x, y],     the headlight lens (a dying beam, maybe)
   "tail": [x, y],     the tail light (red)
   "inside": [x, y],   the open door: where you'd crouch in out of sight
   "cover": [x0, x1]}  the body's extent, for the shadow it throws
"""
import json
import math
import os
import random

from .core import Canvas, Ramp, fbm, bayer, clamp, mix, save, ART
from . import palette as P

H = 58                     # every car canvas: floor on row 57
FLOOR = H - 1
PAD = 16                   # room on the left for a tailgate / back doors swung open
INTERIOR = Ramp((6, 6, 7), (11, 11, 13), (18, 18, 20), (28, 28, 30))
TRIM = Ramp((20, 20, 22), (30, 30, 33), (42, 42, 45), (56, 56, 58))       # door cards, seats

# (x, h) profiles: x from the back bumper, h up from the floor. belt: the
# window line. pillars: x of the pillars between windows. doors: (x0, x1,
# hinge) spans. wheels: x of the wheel centres.
STYLES = {
    "estate": dict(body=[(2, 6), (2, 23), (6, 33), (64, 34), (80, 24), (101, 21), (103, 16), (103, 6)],
                   belt=23, pillars=[8, 30, 54], doors=[(30, 54), (54, 78)], wheels=(20, 84), r=6),
    "hatch": dict(body=[(2, 6), (2, 22), (10, 32), (52, 33), (66, 24), (83, 21), (85, 16), (85, 6)],
                  belt=22, pillars=[32], doors=[(32, 60)], wheels=(17, 69), r=6),
    "mpv": dict(body=[(2, 6), (2, 30), (5, 36), (70, 37), (88, 24), (98, 21), (99, 16), (99, 6)],
                belt=22, pillars=[18, 42, 66], doors=[(42, 66), (66, 86)], wheels=(19, 80), r=6),
    "saloon": dict(body=[(2, 6), (2, 21), (18, 22), (26, 32), (62, 33), (76, 23), (95, 21), (97, 16), (97, 6)],
                   belt=21, pillars=[28, 46, 64], doors=[(28, 46), (46, 70)], wheels=(19, 79), r=6),
    "van": dict(body=[(2, 6), (2, 50), (4, 52), (86, 52), (88, 48), (100, 30), (115, 26), (117, 20), (117, 6)],
                belt=30, pillars=[88], doors=[(88, 104)], wheels=(20, 96), r=7, glass_from=88),
}


def _inside(poly, x, y):
    """Point in polygon (even-odd), in canvas coordinates."""
    c = False
    j = len(poly) - 1
    for i in range(len(poly)):
        xi, yi = poly[i]
        xj, yj = poly[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi + 1e-9) + xi:
            c = not c
        j = i
    return c


class Car:
    """One car being drawn: its profile placed on the canvas."""

    def __init__(self, style, paint, seed, burnt=False):
        self.s = STYLES[style]
        self.style = style
        self.paint = P.SOOT if burnt else paint
        self.burnt = burnt
        self.rng = random.Random(seed)
        self.n = fbm(seed, 64)
        L = max(x for x, _ in self.s["body"])
        self.L = L
        self.cv = Canvas(PAD + L + 6, H)
        self.poly = [(PAD + x, FLOOR - h) for x, h in self.s["body"]]
        self.belt = FLOOR - self.s["belt"]
        self.roof = min(y for _, y in self.poly)
        self.mask = [[_inside(self.poly, x + 0.5, y + 0.5) for x in range(self.cv.w)] for y in range(H)]

    def X(self, x):
        return PAD + x

    def body(self):
        cv, n, s = self.cv, self.n, self.s
        g0 = self.X(s.get("glass_from", 0))
        for y in range(H):
            for x in range(cv.w):
                if not self.mask[y][x]:
                    continue
                edge = not all(self._m(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                deep = all(self._m(x + dx, y + dy) for dx in (-2, 0, 2) for dy in (-2, 0, 2))
                if y < self.belt and deep and x >= g0:
                    v = 0.25 + (0.4 if (x - y * 1.3) % 37 < 5 else 0) + bayer(x, y) * 0.15
                    col = INTERIOR.at(0.4, x, y) if self.burnt else P.CAR_GLASS.at(v, x, y)
                    cv.px(x, y, col, 0.3)
                    continue
                v = 0.55 - (y - self.belt) * 0.022 + (n(x, y) - 0.5) * 0.12
                if edge and y < self.belt + 2:
                    v = 0.85
                if y == self.belt + 5:
                    v -= 0.2                                     # the crease along the side
                if self.burnt:
                    v = 0.3 + (n(x * 3, y * 3) - 0.5) * 0.5
                    if n(x * 2 + 9, y * 2) > 0.62:
                        cv.px(x, y, P.RUST.at(0.2 + (n(x * 5, y * 5) - 0.5) * 0.6, x, y), 0.7)
                        continue
                cv.px(x, y, self.paint.at(v, x, y), 0.8 if not edge else 0.9)
        for px_ in s["pillars"]:                                 # pillars between the windows
            for y in range(self.roof, self.belt):
                for k in range(2):
                    if self._m(self.X(px_) + k, y):
                        cv.px(self.X(px_) + k, y, self.paint.at(0.45 + k * 0.15, px_, y), 0.85)
        for x in range(cv.w):                                    # sill, bumpers
            for y in range(FLOOR - 9, FLOOR - 6):
                if self.mask[y][x]:
                    cv.px(x, y, self.paint[0] if y == FLOOR - 7 else self.paint.at(0.3, x, y), 0.5)
        for x in list(range(self.X(0), self.X(7))) + list(range(self.X(self.L - 6), self.X(self.L + 1))):
            for y in range(FLOOR - 12, FLOOR - 8):
                if self.mask[y][x]:
                    cv.px(x, y, P.TYRE.at(0.5 if y == FLOOR - 12 else 0.2, x, y), 0.6)

    def _m(self, x, y):
        return 0 <= x < self.cv.w and 0 <= y < H and self.mask[y][x]

    def wheels(self, rims=False):
        cv = self.cv
        r = self.s["r"]
        drop = 2 if rims else 0
        wy = FLOOR - r + drop
        for wx in self.s["wheels"]:
            wx = self.X(wx)
            for y in range(wy - r - 3, FLOOR + 1):
                for x in range(wx - r - 3, wx + r + 4):
                    d = math.hypot(x - wx, y - wy)
                    if d < r + 2.5 and self._m(x, y):
                        cv.px(x, y, (3, 3, 4), 0.1)              # the arch
                    if rims:
                        if d < r - 2:
                            col = P.RUST.at(0.4 - d * 0.06, x, y) if d > 1.5 else P.SOOT[0]
                            cv.px(x, y, col, 0.7)
                    elif d < r:
                        col = P.TYRE.at(0.5 - d * 0.05, x, y)
                        if d < r * 0.5:
                            col = P.CHROME.at(0.4 - d * 0.1, x, y)
                        cv.px(x, y, col, 0.7 if d < r * 0.5 else 0.55)

    def handles(self):
        for d0, d1 in self.s["doors"]:
            x = self.X(d0) + 3
            for y in range(self.belt + 1, FLOOR - 8):
                if self._m(self.X(d0), y):
                    self.cv.px(self.X(d0), y, self.paint[0], 0.4)
            self.cv.rect(x, self.belt + 3, 3, 1, P.CHROME[1], 0.95)

    def lights(self):
        cv = self.cv
        hx, hy = self.X(self.L - 2), self.belt + 1
        cv.rect(hx - 1, hy, 3, 3, P.UPVC[2] if not self.burnt else P.SOOT[0], 0.9)
        tx, ty = self.X(2), self.belt
        cv.rect(tx, ty, 2, 4, P.RED[0] if not self.burnt else P.SOOT[1], 0.9)
        return [hx, hy + 1], [tx + 1, ty + 2]

    def door_open(self, d0, d1, what="seat"):
        """A door swung open toward you: the hole it leaves (the dark inside,
        a seat, the wheel), and the door itself, foreshortened, hanging off
        its front hinge and coming nearer (lower) at its free edge."""
        cv = self.cv
        x0, x1 = self.X(d0), self.X(d1)
        top = self.roof + 2
        bot = FLOOR - 8
        for y in range(top, bot):
            for x in range(x0 + 1, x1):
                if self._m(x, y) and self._m(x, y - 2):
                    cv.px(x, y, INTERIOR.at(0.2 + (0.15 if y > self.belt + 4 else 0), x, y), 0.15)
        # What's in there: a seat back and headrest, the wheel (front door).
        sx = x0 + (x1 - x0) // 3
        for y in range(self.belt - 7, bot - 1):
            for x in range(sx, sx + 6):
                if self._m(x, y):
                    cv.px(x, y, TRIM.at(0.35 + (0.2 if x == sx else 0), x, y), 0.6)
        cv.rect(sx + 1, self.belt - 10, 4, 3, TRIM[2], 0.6)
        cv.rect(sx - 2, bot - 6, 14, 3, TRIM.at(0.3, sx, bot), 0.6)    # the seat base
        if what == "wheel":
            for a in range(0, 360, 30):
                x = int(x1 - 6 + 4 * math.cos(math.radians(a)) * 0.5)
                y = int(self.belt + 1 + 4 * math.sin(math.radians(a)))
                cv.px(x, y, TRIM[1], 0.6)
        # The door: inner face toward you, foreshortened to a third.
        w = max(5, (x1 - x0) * 34 // 100)
        drop = 6
        for x in range(x1 - w, x1 + 1):
            t = (x1 - x) / w                                     # 0 at the hinge, 1 at the free edge
            dy = int(round(drop * t))
            dtop = top + dy + 1
            for y in range(dtop, bot + dy):
                glass = y < self.belt + dy
                if glass:
                    col = P.CAR_GLASS.at(0.3 + (0.4 if (x + y) % 9 < 2 else 0), x, y)
                else:
                    col = TRIM.at(0.45 - (y - self.belt - dy) * 0.02, x, y)
                if x == x1 - w or y == dtop or y == bot + dy - 1:
                    col = self.paint.at(0.6 if y == dtop else 0.35, x, y)   # the door's edge, painted
                cv.px(x, y, col, 0.7)
        return [x0 + (x1 - x0) // 2, FLOOR]

    def grime(self):
        for x in range(self.cv.w):
            for y in range(FLOOR - 12, FLOOR - 6):
                if self.mask[y][x] and self.rng.random() < 0.25:
                    self.cv.darken(x, y, 0.75)

    def write(self, name, anchors):
        save(self.cv, "jam/" + name)
        xs = [x for x, _ in self.poly]
        anchors = dict(anchors, size=[self.cv.w, H], cover=[min(xs), max(xs)])
        with open(os.path.join(ART, "jam", name + ".json"), "w") as f:
            json.dump(anchors, f, indent=1)


def estate():
    c = Car("estate", P.CAR_PAINT[3], 501)
    c.body()
    c.wheels()
    c.handles()
    head, tail = c.lights()
    c.grime()
    inside = c.door_open(54, 78, what="wheel")
    c.write("estate", {"head": head, "tail": tail, "inside": inside})


def hatch():
    """The tailgate up off the back of the roof, a case half out of the boot."""
    c = Car("hatch", P.CAR_PAINT[4], 502)
    c.body()
    c.wheels()
    c.handles()
    head, tail = c.lights()
    c.grime()
    cv = c.cv
    # The tailgate: hinged at the roof's back edge, swung up and back.
    hx, hy = c.X(10), c.roof
    for t in range(18):
        x = hx - int(t * 0.75)
        y = hy - int(t * 0.6)
        for k in range(5):
            glass = 3 < t < 15 and 1 <= k <= 3
            col = P.CAR_GLASS.at(0.3 + (0.4 if t % 7 < 2 else 0), x, y) if glass else c.paint.at(0.65 - k * 0.1, x, y)
            cv.px(x, y + k, col, 0.8)
    cv.rect(hx - 14, hy - 10, 2, 2, P.RED[0], 0.9)               # its brake light
    for y in range(c.roof + 2, FLOOR - 9):                       # the boot, open: dark
        for x in range(c.X(3), c.X(14)):
            if c._m(x, y):
                cv.px(x, y, INTERIOR.at(0.15, x, y), 0.15)
    for y in range(FLOOR - 20, FLOOR - 9):                       # a suitcase half out
        for x in range(c.X(-6), c.X(8)):
            v = 0.45 + (0.2 if y == FLOOR - 20 else 0) - (0.15 if x == c.X(-6) else 0)
            cv.px(x, y, P.FABRIC.at(v, x, y), 0.8)
    cv.rect(c.X(-2), FLOOR - 22, 5, 2, P.TYRE[2], 0.8)           # its handle
    inside = c.door_open(32, 60, what="wheel")
    c.write("hatch", {"head": head, "tail": tail, "inside": inside})


def mpv():
    """The sliding door run back along its rail, a child seat in the gap."""
    c = Car("mpv", P.CAR_PAINT[2], 503)
    c.body()
    c.wheels()
    c.handles()
    head, tail = c.lights()
    c.grime()
    cv = c.cv
    x0, x1 = c.X(42), c.X(66)
    top, bot = c.roof + 2, FLOOR - 8
    saved = {(x, y): cv.get(x, y) for x in range(x0, x1) for y in range(top, bot)}
    for y in range(top, bot):                                    # the gap: dark inside
        for x in range(x0, x1):
            if c._m(x, y) and c._m(x, y - 2):
                cv.px(x, y, INTERIOR.at(0.2, x, y), 0.15)
    sx = x0 + 6                                                  # the child seat: high sides, a harness
    for y in range(c.belt - 6, bot - 3):
        for x in range(sx, sx + 10):
            side = x in (sx, sx + 9) or y == c.belt - 6
            cv.px(x, y, TRIM.at(0.5 if side else 0.3, x, y), 0.6)
    for y in range(c.belt - 3, bot - 4):
        cv.px(sx + 3, y, TRIM[3], 0.7)
        cv.px(sx + 6, y, TRIM[3], 0.7)
    # The door, slid back over the rear panel, a pixel nearer.
    for (x, y), col in saved.items():
        nx, ny = x - 20, y + 1
        if col is not None and c._m(nx, ny) and ny < bot:
            cv.px(nx, ny, col, 0.85)
    for y in range(top + 1, bot + 1):
        cv.px(x1 - 21, y, c.paint[0], 0.4)
    c.write("mpv", {"head": head, "tail": tail, "inside": [x0 + 12, FLOOR]})


def saloon():
    c = Car("saloon", P.CAR_PAINT[5], 504)
    c.body()
    c.wheels()
    c.handles()
    head, tail = c.lights()
    c.grime()
    c.door_open(28, 46)
    inside = c.door_open(46, 70, what="wheel")
    c.write("saloon", {"head": head, "tail": tail, "inside": inside})


def _mark(cv, cx, cy, r, ramp, rng, drips=True):
    """The crossroads' mark: a circle, and a cross through it whose arms run
    out past the edge, like two roads meeting. Sprayed: soft edges, drips."""
    for a in range(0, 720):
        t = math.radians(a / 2.0)
        for w in (0, 1):
            x = int(round(cx + (r - w) * math.cos(t)))
            y = int(round(cy + (r - w) * math.sin(t)))
            cv.px(x, y, ramp.at(0.6, x, y), 0.9)
    ext = r + max(3, r // 3)
    for k in range(-ext, ext + 1):
        for w in (0, 1):
            cv.px(cx + k, cy + w, ramp.at(0.6, cx + k, cy), 0.9)
            cv.px(cx + w, cy + k, ramp.at(0.6, cx, cy + k), 0.9)
    for _ in range(r * 3):                                       # overspray
        a = rng.uniform(0, math.tau)
        d = rng.choice((r + 2, r - 2, rng.uniform(0, ext)))
        x, y = int(cx + d * math.cos(a)), int(cy + d * math.sin(a))
        if bayer(x, y) < 0.0:
            cv.px(x, y, ramp[0], 0.85)
    if drips:
        for dx in (-r, -1, r // 2, ext - 1):
            L = rng.randint(3, 3 + r // 2)
            for t in range(L):
                cv.px(cx + dx, cy + abs(dx) // 3 + 2 + t, ramp[0] if t > L // 2 else ramp[1], 0.85)


def van():
    """The crossroads went through it: the back doors hanging open, the
    load space dark and empty, their mark sprayed on the side."""
    c = Car("van", P.CAR_PAINT[2], 505)
    c.body()
    c.wheels()
    c.handles()
    head, tail = c.lights()
    c.grime()
    cv = c.cv
    for x in range(c.X(4), c.X(86)):                             # panel ribs along the load space
        if (x - c.X(4)) % 21 == 0:
            for y in range(c.roof + 3, FLOOR - 10):
                cv.px(x, y, c.paint.at(0.35, x, y), 0.6)
    for y in range(c.roof + 2, FLOOR - 9):                       # the back: open, black inside
        for x in range(c.X(2), c.X(6)):
            cv.px(x, y, INTERIOR[0], 0.1)
    # The near back door swung right round toward you: a tall narrow panel
    # behind the van, nearer (lower) at its free edge.
    for x in range(c.X(-12), c.X(2)):
        t = (c.X(2) - x) / 14.0
        dy = int(round(5 * t))
        for y in range(c.roof + 2 + dy, FLOOR - 8 + dy):
            v = 0.5 - t * 0.15 + (c.n(x, y) - 0.5) * 0.1
            col = c.paint.at(v, x, y)
            if c.roof + 6 + dy <= y < c.roof + 14 + dy and 0.2 < t < 0.85:
                col = P.CAR_GLASS.at(0.35, x, y)
            if x == c.X(-12):
                col = c.paint[0]
            cv.px(x, y, col, 0.75)
    _mark(cv, c.X(46), c.roof + 22, 11, P.SPRAY_BLACK, random.Random(506))
    for _ in range(6):                                           # their boot prints in the grime
        x = c.rng.randrange(c.X(10), c.X(80))
        cv.rect(x, FLOOR - 13, 2, 1, P.SOIL[1], 0.5)
    inside = [c.X(6), FLOOR]
    c.write("van", {"head": head, "tail": tail, "inside": inside, "mark": [c.X(46), c.roof + 22]})


def burnt():
    """Burnt out: no glass, no paint, sat on its rims, the roof sagged."""
    c = Car("saloon", None, 507, burnt=True)
    c.body()
    c.wheels(rims=True)
    head, tail = c.lights()
    cv = c.cv
    for x in range(c.X(30), c.X(60)):                            # the roof sagged in the middle
        d = 1 if c.X(38) < x < c.X(54) else 0
        if d and cv.get(x, c.roof) is not None:
            cv.px(x, c.roof, None)
            cv.c[c.roof][x] = None
    for y in range(c.roof + 1, c.belt):                          # where the glass was: black, a few embers' glow
        for x in range(cv.w):
            if c._m(x, y) and c._m(x, y - 2) and c._m(x, y + 2) and cv.get(x, y) in P.CAR_GLASS.cols + INTERIOR.cols:
                cv.px(x, y, INTERIOR[0], 0.1)
    c.write("burnt", {"head": head, "tail": tail, "inside": [c.X(50), FLOOR], "fire": [c.X(48), c.belt]})


# ---------------------------------------------------------------- fire, smoke
def fire():
    """Flames, 8 frames of 40x56: five tongues off a burning base, each
    swaying and stretching on its own beat, torn up by noise, white-yellow
    at the root, dark orange where they tear off. Drawn unshaded in game."""
    FW, FH, N = 40, 56, 8
    cv = Canvas(FW * N, FH)
    n = fbm(601, 64)
    hot = Ramp((96, 40, 16), (150, 70, 26), (198, 112, 44), (230, 160, 80), (246, 214, 150))
    tongues = [(8, 30, 5.0, 0.0), (14, 44, 6.0, 1.7), (20, 54, 7.0, 3.1), (27, 40, 6.0, 4.4), (33, 26, 4.5, 5.6)]
    for f in range(N):
        ph = f / N * math.tau
        for y in range(FH):
            for x in range(FW):
                k = 1 - y / (FH - 1)                             # 0 at the base, 1 at the top
                best = 0.0
                for cx, hgt, w, p0 in tongues:
                    hh = (hgt + 7 * math.sin(ph + p0 * 1.3)) / FH
                    if k > hh:
                        continue
                    t = k / hh
                    sway = math.sin(t * 3.2 - ph * 2 + p0) * 3.0 * t
                    width = w * (1 - t) ** 0.85 + 0.6
                    d = abs(x - (cx + sway)) / width
                    if d < 1:
                        best = max(best, (1 - d) * (1 - t * 0.55))
                flick = n(x * 3, (y + f * 7) * 3)
                v = best + (flick - 0.5) * 0.55
                if k < 0.12:
                    v = max(v, (1 - abs(x - FW / 2) / (FW / 2)) * 0.8 * (1 - k / 0.12) + (flick - 0.5) * 0.4)
                if v < 0.16:
                    continue
                cv.px(f * FW + x, y, hot.at(clamp(v * 0.85 + (1 - k) * 0.25 - 0.1), x, y, dither=0.6), 0.5)
    save(cv, "jam/fire")


def smoke():
    """Smoke, 8 frames of 48x80: a column thickening as it rises and leans
    off with the wind. Mid grey: the fire under it is what shows it."""
    FW, FH, N = 48, 80, 8
    cv = Canvas(FW * N, FH)
    n = fbm(611, 64)
    grey = Ramp((20, 20, 21), (30, 30, 31), (42, 41, 41), (56, 55, 54))
    for f in range(N):
        for y in range(FH):
            for x in range(FW):
                k = 1 - y / (FH - 1)
                cx = FW * 0.35 + k * FW * 0.35                   # leaning off downwind
                w = 4 + k * 16
                d = abs(x - cx) / w
                v = (1 - d) * 0.9 + (n(x * 2, (y + f * 10) * 2) - 0.5) * 1.1 - k * 0.3
                if v < 0.25 or bayer(x, y) > v * 1.4 - 0.2:
                    continue
                cv.px(f * FW + x, y, grey.at(clamp(v - 0.1) * (1 - k * 0.4), x, y), 0.4)
    save(cv, "jam/smoke")


# ---------------------------------------------------------------- dropped
def strewn():
    """What people dropped running: 8 frames of 24x12, lying on the road."""
    FW, FH = 24, 12
    cv = Canvas(FW * 8, FH)
    rng = random.Random(621)

    def at(f, x, y, col, h=0.7):
        cv.px(f * FW + x, y, col, h)

    for x in range(2, 22):                                       # 0 a suitcase on its side
        for y in range(4, 12):
            at(0, x, y, P.FABRIC.at(0.5 - (y - 4) * 0.04 + (0.15 if y == 4 else 0), x, y), 0.8)
    for x in (8, 15):
        for y in range(4, 12):
            at(0, x, y, P.FABRIC[0], 0.4)
    for x in range(9, 15):
        at(0, x, 3, P.TYRE[2], 0.9)
    for x in range(3, 21):                                       # 1 a holdall, slumped
        top = 6 - int(2 * math.sin(math.pi * (x - 3) / 18))
        for y in range(top, 12):
            at(1, x, y, P.TARP.at(0.6 - (y - top) * 0.06, x, y), 0.7)
    for x in range(7, 17):
        at(1, x, 3 if 9 < x < 15 else 4, P.TARP[0], 0.8)
    for x in range(1, 23):                                       # 2 a coat, flat, a sleeve out
        for y in range(8, 12):
            if not (x > 17 and y < 10):
                at(2, x, y, P.FABRIC.at(0.25 + rng.random() * 0.2, x, y), 0.5)
    for x in range(8, 12):                                       # 3 a teddy, face down
        for y in range(6, 12):
            at(3, x, y, P.HAY.at(0.35 + (0.2 if y == 6 else 0), x, y), 0.7)
    at(3, 7, 7, P.HAY[1])
    at(3, 12, 7, P.HAY[1])
    at(3, 13, 10, P.HAY[1])
    at(3, 6, 10, P.HAY[1])
    for k, x0 in enumerate((3, 9, 15)):                          # 4 water bottles, one crushed
        for x in range(x0, x0 + 5):
            for y in range(9 if k == 1 else 8, 12):
                at(4, x, y, P.WINDOW_TV.at(0.3 + (0.3 if y == 8 else 0), x, y), 0.6)
        at(4, x0 + 5, 10, P.WINDOW_TV[2], 0.8)
    for x in range(2, 20):                                       # 5 a sleeping bag, rolled
        for y in range(6, 12):
            ring = (x - 2) % 5 == 0
            at(5, x, y, P.TAPE_BLUE.at(0.2 if ring else 0.7 - (y - 6) * 0.08, x, y), 0.7)
    for x in range(9, 15):                                       # 6 a child's shoe
        for y in range(8, 12):
            at(6, x, y, P.KID_TRAINERS[1] if y < 10 else P.KID_TRAINERS[2], 0.7)
    at(6, 9, 7, P.KID_TRAINERS[1])
    for _ in range(9):                                           # 7 papers, blown
        x, y = rng.randrange(2, 20), rng.randrange(7, 12)
        for k in range(3):
            at(7, x + k, y, P.PAPER.at(0.3 + rng.random() * 0.4, x, y), 0.6)
    save(cv, "jam/strewn")


# ------------------------------------------------------------- the paint
FONT = {   # 3x5 stencil capitals: the gaps where a stencil's bridges are
    "A": ["010", "101", "111", "101", "101"], "C": ["111", "100", "100", "100", "111"],
    "D": ["110", "101", "101", "101", "110"], "E": ["111", "100", "110", "100", "111"],
    "H": ["101", "101", "111", "101", "101"], "I": ["111", "010", "010", "010", "111"],
    "K": ["101", "110", "100", "110", "101"], "L": ["100", "100", "100", "100", "111"],
    "M": ["101", "111", "111", "101", "101"], "N": ["101", "111", "111", "111", "101"],
    "O": ["111", "101", "101", "101", "111"], "P": ["111", "101", "111", "100", "100"],
    "R": ["110", "101", "110", "101", "101"], "S": ["111", "100", "111", "001", "111"],
    "T": ["111", "010", "010", "010", "010"], "V": ["101", "101", "101", "101", "010"],
    "W": ["101", "101", "111", "111", "101"], "Y": ["101", "101", "010", "010", "010"],
    "0": ["111", "101", "101", "101", "111"], "1": ["010", "110", "010", "010", "111"],
    "2": ["111", "001", "111", "100", "111"], "3": ["111", "001", "011", "001", "111"],
    "4": ["101", "101", "111", "001", "001"], "7": ["111", "001", "010", "010", "010"],
    "-": ["000", "000", "111", "000", "000"], "/": ["001", "001", "010", "100", "100"],
    ">": ["100", "010", "001", "010", "100"], " ": ["000", "000", "000", "000", "000"],
}


def _stencil(cv, x, y, text, ramp, scale=2, rng=None):
    """Stencil capitals, scale x the 3x5 font, sprayed: a dry pixel here and
    there, a little overspray round the letters."""
    cx = x
    for ch in text:
        g = FONT.get(ch, FONT[" "])
        for r, line in enumerate(g):
            for c, bit in enumerate(line):
                if bit != "1":
                    continue
                for dy in range(scale):
                    for dx in range(scale):
                        px_, py_ = cx + c * scale + dx, y + r * scale + dy
                        if rng and scale > 1 and rng.random() < 0.08:
                            continue                             # dry
                        # A stencil's bridge: a gap through the middle of tall strokes.
                        if ch in "OD0" and r == 2 and c != 1 and dy == 0:
                            continue
                        cv.px(px_, py_, ramp.at(0.5 + (rng.random() - 0.5) * 0.4 if rng else 0.5, px_, py_), 0.95)
        cx += (len(g[0]) + 1) * scale
    if rng and scale > 1:
        for _ in range(len(text) * 4):
            px_ = rng.randrange(x - 1, cx)
            py_ = rng.randrange(y - 2, y + 5 * scale + 2)
            if cv.get(px_, py_) is None and bayer(px_, py_) < -0.3:
                cv.px(px_, py_, ramp[0], 0.9)
    return cx


def stencils():
    """The line's paint, 6 frames of 96x28. Sprayed through stencils on
    walls, bridge piers, the petrol station's shutters. White, with the
    line's red bar under the orders. No names: the line doesn't sign them."""
    FW, FH = 96, 28
    cv = Canvas(FW * 6, FH)
    rng = random.Random(631)
    W_ = P.SPRAY_WHITE
    rows = [
        ("EVAC >", 2),
        ("STAY INDOORS", 2),
        ("CHECKPOINT 3 MI >", 1),
        ("CLEARED 14/10", 1),
        (None, 0),                                               # the search mark
        ("DO NOT APPROACH", 1),
    ]
    for f, (text, sc) in enumerate(rows):
        ox = f * FW
        if text is None:
            # The search mark: a big X, the date above, the team left,
            # hazards right, the dead found below (2).
            for t in range(-11, 12):
                for w in (0, 1):
                    cv.px(ox + 48 + t + w, 14 + t, W_.at(0.6, t, w), 0.95)
                    cv.px(ox + 48 - t + w, 14 + t, W_.at(0.6, t, w), 0.95)
            _stencil(cv, ox + 40, 0, "1410", W_, 1, rng)
            _stencil(cv, ox + 28, 12, "L4", W_, 1, rng)
            _stencil(cv, ox + 62, 12, "-", W_, 1, rng)
            _stencil(cv, ox + 46, 23, "2", W_, 1, rng)
            continue
        tw = sum((len(FONT.get(ch, FONT[" "])[0]) + 1) * sc for ch in text) - sc
        x = ox + (FW - tw) // 2
        y = (FH - 5 * sc) // 2 - 3
        _stencil(cv, x, y, text, W_, sc, rng)
        for xx in range(x, x + tw):                              # the red bar: the line's
            for yy in (y + 5 * sc + 3, y + 5 * sc + 4):
                if rng.random() > 0.06:
                    cv.px(xx, yy, P.RED.at(0.4, xx, yy), 0.95)
        if rng.random() < 0.7:                                   # a run of paint
            dx = rng.randrange(x, x + tw)
            for t in range(rng.randint(2, 5)):
                cv.px(dx, y + 5 * sc + 5 + t, P.RED[0], 0.9)
    save(cv, "jam/stencils")


def mark():
    """The crossroads' mark on its own, for walls: frame 0 pale paint (on
    brick, on concrete), frame 1 dark (on pale things)."""
    cv = Canvas(80, 40)
    _mark(cv, 20, 18, 11, P.SPRAY_WHITE, random.Random(641))
    _mark(cv, 60, 18, 11, P.SPRAY_BLACK, random.Random(642))
    save(cv, "jam/mark")


def tracks():
    """The floodlight truck's tracks, 128x12, tiling: mud off a farm gate,
    double tyres, the tread smeared thinner as it goes. Laid over the road."""
    W, H_ = 128, 12
    cv = Canvas(W, H_)
    n = fbm(651, 128)
    for x in range(W):
        for y0 in (2, 7):
            for y in range(y0, y0 + 3):
                dens = 0.55 + (n(x * 2, y0) - 0.5) * 0.6
                tread = (x + (y - y0) * 2) % 6 < 3
                if tread and bayer(x, y) < dens - 0.5:
                    cv.px(x, y, P.MUD.at(0.25 + (n(x * 6, y * 6) - 0.5) * 0.4, x, y), 0.4)
    save(cv, "jam/tracks")


def build():
    estate()
    hatch()
    mpv()
    saloon()
    van()
    burnt()
    fire()
    smoke()
    strewn()
    stencils()
    mark()
    tracks()
