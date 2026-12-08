"""Back gardens: the quiet route behind the street.

  garden/rear_a, rear_b   224x216 backs of the terrace (back door, kitchen window)
  garden/ground           128x48, repeats sideways: dead lawn over dark soil
  garden/tufts            3 frames of 16x10 dead grass, scattered on top
  garden/fence            a dividing fence between two gardens, seen end on (vault it)
  garden/wall             a tall brick dividing wall (too high: find another way)
  garden/shed             a shed with a low felt roof you can climb onto
  garden/gate             the alley gate at the end of the gardens
  garden/washing_line     posts, a sagging line, a child's t-shirt
  garden/bike             a kid's bike on its side

The house x layout matches interior.py: the kitchen and its back door are on
the right of each house (local x 160..216, door at 192..210).
"""
import math
import random

from .core import Canvas, fbm, bayer, clamp, bevel_box, mix, save
from . import palette as P
from .street import _bricks, _stone, window, FACADE_W, FACADE_H


def rear(name, styles, seed, door_col):
    """The back of a terrace house. styles: [living, kitchen, bedroom, bathroom]."""
    W, H = FACADE_W, FACADE_H
    cv = Canvas(W, H)
    n = fbm(seed + 3, 32)
    for y in range(10, 56):                                    # the back slope of the roof
        for x in range(W):
            if y < 14:
                cv.px(x, y, P.SLATE.at(0.15, x, y), 0.9)
                continue
            v = 0.28 + (y - 14) * 0.006 + (n(x, y) - 0.5) * 0.25
            h = 0.75
            if (y - 14) % 5 == 4 or (x + (3 if ((y - 14) // 5) % 2 else 0)) % 7 == 0:
                v -= 0.18
                h = 0.4
            cv.px(x, y, P.SLATE.at(v, x, y), h)
    for x in range(W):
        cv.px(x, 54, P.LAMP_METAL[1], 0.6)
        cv.px(x, 55, P.LAMP_METAL[0], 0.5)
    _bricks(cv, 0, 0, 18, 12, seed + 5, damp=False)            # the stack, from behind
    cv.rect(0, 0, 18, 2, P.PEBBLEDASH[1], 0.95)
    _bricks(cv, 0, 56, W, H - 56, seed)
    for y in range(56, H):
        cv.darken(0, y, 0.6)
        cv.darken(W - 1, y, 0.75)
    for x in range(W):
        cv.px(x, 134, P.BRICK[3], 0.9)
    # First floor: bedroom (over the living room), frosted bathroom.
    window(cv, 92, 72, 40, 44, styles[2], seed + 11)
    window(cv, 170, 78, 26, 30, styles[3], seed + 12)
    for yy in range(82, 104):                                  # frosting
        for xx in range(174, 192):
            if bayer(xx, yy) < -0.2:
                cv.px(xx, yy, P.WINDOW_DARK[3], 0.3)
    # Soil stack down from the bathroom.
    for y in range(60, H):
        cv.rect(204, y, 3, 1, P.LAMP_METAL[2] if y % 26 else P.LAMP_METAL[3], 0.9)
    # Ground floor: living room window, kitchen window, back door.
    window(cv, 112, 156, 36, 40, styles[0], seed + 13)
    window(cv, 162, 156, 24, 30, styles[1], seed + 14)
    cv.rect(190, 154, 22, 62, (4, 4, 5), 0.0)                  # door reveal
    _stone(cv, 188, 150, 26, 4, seed + 20)
    bevel_box(cv, 192, 158, 18, 56, door_col, seed=seed + 21, base=0.5, edge=0.15, height=0.75)
    cv.rect(195, 162, 12, 18, P.WINDOW_DARK[2], 0.3)           # the door's glass panel
    cv.rect(200, 162, 1, 18, door_col[2], 0.8)
    cv.px(207, 186, P.CHROME[2], 1.0)
    cv.rect(190, 214, 22, 2, P.PEBBLEDASH[2], 0.9)
    # A drain and an outside tap.
    cv.rect(156, 208, 8, 8, P.LAMP_METAL[0], 0.3)
    cv.rect(150, 188, 3, 2, P.CHROME[1], 0.9)
    for y in range(H - 10, H):
        for x in range(W):
            if bayer(x, y) < (y - H + 10) * 0.07:
                cv.darken(x, y, 0.8)
    save(cv, "garden/" + name)


def ground():
    W, H = 128, 48
    cv = Canvas(W, H)
    n = fbm(21, 128)
    for y in range(H):
        for x in range(W):
            if y < 5:
                v = 0.55 - y * 0.08 + (n(x * 2, y) - 0.5) * 0.5
                col = P.DEAD_GRASS.at(v, x, y)
                h = 0.9 - y * 0.1
            else:
                v = 0.45 - (y - 5) * 0.012 + (n(x, y) - 0.5) * 0.35
                col = P.SOIL.at(v, x, y)
                h = 0.5
            cv.px(x, y, col, h)
    rng = random.Random(22)
    for _ in range(26):                                          # stones in the soil
        sx, sy = rng.randrange(W - 2), rng.randrange(8, H - 2)
        cv.rect(sx, sy, rng.choice((1, 2)), 1, P.SOIL[3], 0.8)
    save(cv, "garden/ground")


def tufts():
    cv = Canvas(48, 10)
    rng = random.Random(31)
    for f in range(3):
        for _ in range(9 + f * 3):
            bx = f * 16 + rng.randint(1, 14)
            hgt = rng.randint(3, 9)
            lean = rng.choice((-1, 0, 1))
            for i in range(hgt):
                x = bx + (lean * i) // 4
                cv.px(x, 9 - i, P.DEAD_GRASS.at(0.25 + i * 0.07, x, i), 0.6 + i * 0.03)
    save(cv, "garden/tufts")


def fence():
    """A dividing fence seen nearly end on: a post at the front, the panel
    running away from you (boards narrowing), a capping rail. 24x56."""
    W, H = 24, 56
    cv = Canvas(W, H)
    n = fbm(41, 32)
    for x in range(2, W - 4):
        k = (x - 2) / (W - 6)                                  # 0 back .. 1 front
        top = int(10 - k * 6)
        for y in range(top, H):
            board = int(k * 9)
            v = 0.3 + k * 0.35 + (n(x, y) - 0.5) * 0.25 - (0.15 if board % 2 else 0)
            col = P.FENCE_WOOD.at(v, x, y)
            if y in (top + 8, H - 12):
                col = P.FENCE_WOOD[1]                          # the rails behind
            cv.px(x, y, col, 0.5 + k * 0.4)
        cv.px(x, top, P.FENCE_WOOD[4], 0.95)                   # capping
    for y in range(0, H):                                      # the front post
        for x in range(W - 5, W):
            v = [0.25, 0.5, 0.65, 0.55, 0.3][x - (W - 5)] - (0.1 if y > H - 6 else 0)
            cv.px(x, y, P.FENCE_WOOD.at(v, x, y), 0.95)
    cv.rect(W - 6, 0, 7, 2, P.FENCE_WOOD[3], 1.0)               # post cap
    save(cv, "garden/fence")


def wall():
    """A tall brick wall between two gardens, end on, with a coping. 20x84."""
    W, H = 20, 84
    cv = Canvas(W, H)
    _bricks(cv, 0, 4, W, H - 4, 51)
    for x in range(W):
        cv.darken(x, 4, 0.7)
    _stone(cv, -1, 0, W + 2, 5, 52)
    for y in range(4, H):
        cv.darken(0, y, 0.6)
        cv.darken(1, y, 0.8)
    save(cv, "garden/wall")


def shed():
    """A shiplap shed, long side on, pent roof of felt. 80x60. The roof top
    (where you stand) is at y 4..8 of the sprite."""
    W, H = 80, 60
    cv = Canvas(W, H)
    n = fbm(61, 64)
    for y in range(10, H):
        for x in range(2, W - 2):
            band = (y - 10) % 6
            v = 0.4 + (0.18 if band == 0 else 0) - (0.15 if band == 5 else 0) + (n(x, y) - 0.5) * 0.25
            cv.px(x, y, P.FENCE_WOOD.at(v, x, y), 0.85 if band else 0.95)
    # Roof: felt over a fascia, a little overhang either side.
    for x in range(0, W):
        t = int(4 + (x / W) * 4)
        for y in range(t, 10):
            cv.px(x, y, P.SHED_FELT.at(0.3 + (0.4 if y == t else 0), x, y), 0.9)
        cv.px(x, 10, P.FENCE_WOOD[1], 0.6)
    # Door, hasp + padlock, a window with a cobweb.
    bevel_box(cv, 52, 18, 18, 40, P.FENCE_WOOD, seed=62, base=0.35, edge=0.12, height=0.8)
    cv.rect(66, 34, 2, 4, P.CHROME[1], 1.0)
    cv.rect(66, 38, 2, 2, P.CHROME[2], 1.0)
    cv.rect(12, 20, 22, 14, P.FENCE_WOOD[0], 0.6)
    cv.rect(14, 22, 18, 10, P.WINDOW_DARK[1], 0.25)
    for i in range(5):
        cv.px(14 + i, 22 + i, P.WINDOW_DARK[3], 0.3)
        cv.px(14 + i * 2, 22, P.WINDOW_DARK[3], 0.3)
    for y in range(H - 6, H):                                  # rot at the foot
        for x in range(2, W - 2):
            if bayer(x, y) < (y - H + 6) * 0.12:
                cv.darken(x, y, 0.7)
    save(cv, "garden/shed")


def gate():
    """The alley gate between two brick piers. 40x64."""
    W, H = 40, 64
    cv = Canvas(W, H)
    _bricks(cv, 0, 4, 8, H - 4, 71, damp=True)
    _bricks(cv, W - 8, 4, 8, H - 4, 72, damp=True)
    _stone(cv, -1, 0, 10, 5, 73)
    _stone(cv, W - 9, 0, 10, 5, 74)
    n = fbm(75, 32)
    for x in range(9, W - 9):
        for y in range(10, H - 2):
            v = 0.35 + (n(x, y) - 0.5) * 0.25 - (0.18 if (x - 9) % 5 == 4 else 0)
            cv.px(x, y, P.FENCE_WOOD.at(v, x, y), 0.8)
    for y in (16, H - 12):                                     # ledges and a brace
        cv.rect(9, y, W - 18, 3, P.FENCE_WOOD[3], 0.95)
    for i in range(H - 30):
        x = 10 + int(i * (W - 21) / (H - 30))
        cv.px(x, H - 12 - i, P.FENCE_WOOD[4], 0.95)
    cv.rect(W - 13, 30, 3, 5, P.LAMP_METAL[3], 1.0)            # latch
    save(cv, "garden/gate")


def washing_line():
    W, H = 128, 56
    cv = Canvas(W, H)
    for px_ in (4, W - 5):
        cv.rect(px_, 6, 2, H - 6, P.LAMP_METAL[2], 0.9)
        cv.rect(px_ - 4, 6, 10, 2, P.LAMP_METAL[3], 0.9)
    line = []
    for x in range(6, W - 5):
        t = (x - 6) / (W - 11)
        y = int(8 + 7 * (1 - (2 * t - 1) ** 2))
        line.append((x, y))
        cv.px(x, y, P.UPVC[0], 0.8)
    # A child's t-shirt on the line, and a sock.
    lx, ly = line[44]
    shirt = mix(P.FABRIC[2], (70, 80, 72), 0.4)
    cv.rect(lx - 7, ly + 1, 14, 3, shirt, 0.7)
    cv.rect(lx - 5, ly + 4, 10, 12, shirt, 0.7)
    cv.rect(lx - 2, ly + 7, 4, 3, mix(shirt, (0, 0, 0), 0.4), 0.5)   # a faded print
    for x in range(lx - 5, lx + 5):
        cv.px(x, ly + 15, mix(shirt, (0, 0, 0), 0.3), 0.6)
    sx, sy = line[80]
    cv.rect(sx, sy + 1, 3, 7, P.PAPER[0], 0.7)
    cv.rect(sx, sy + 7, 5, 2, P.PAPER[0], 0.7)
    save(cv, "garden/washing_line")


def bike():
    W, H = 40, 18
    cv = Canvas(W, H)
    for cx in (8, 31):
        for a in range(48):
            x = int(round(cx + 6.5 * math.cos(a / 48 * math.tau)))
            y = int(round(10 + 6.5 * math.sin(a / 48 * math.tau)))
            cv.px(x, y, P.TYRE[2], 0.6)
        cv.px(cx, 10, P.CHROME[1], 0.9)
    for (a, b) in (((8, 10), (17, 5)), ((17, 5), (31, 10)), ((17, 5), (24, 12)), ((24, 12), (31, 10)), ((24, 12), (8, 10))):
        steps = 20
        for i in range(steps + 1):
            x = a[0] + (b[0] - a[0]) * i / steps
            y = a[1] + (b[1] - a[1]) * i / steps
            cv.px(int(x), int(y), P.CAR_PAINT[0][3], 0.8)       # a faded blue frame (red is only blood)
    cv.rect(14, 2, 6, 2, P.TYRE[1], 0.7)                        # saddle
    save(cv, "garden/bike")


def build():
    rear("rear_a", ["curtain", "dark", "curtain", "dark"], 400, P.DOOR_PAINT[0])
    rear("rear_b", ["boarded", "broken", "dark", "dark"], 500, P.DOOR_PAINT[1])
    ground()
    tufts()
    fence()
    wall()
    shed()
    gate()
    washing_line()
    bike()
