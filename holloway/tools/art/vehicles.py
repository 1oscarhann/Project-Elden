"""The line's kit: the patrol 4x4, the floodlight truck, their wheels, a
floodlight stand for the checkpoint, and a muzzle flash.

Vehicles are drawn side on, facing RIGHT, wheels separate (so they turn).
Each writes art/line/<name>.json with the anchors the game needs, so the
Vehicle scene never hardcodes a pixel:
  {"size": [w, h],              the sprite; the node is at the bottom centre
   "wheels": [[x, y, r], ...],  wheel centres and radii, sprite pixels
   "head": [x, y],              the headlight lens
   "tail": [x, y],              the tail light (red)
   "flood": [x, y]}             the floodlight lens (the truck)
Everything here is the line's flat olive drab; the only colour on them is a
red stencil (their mark, like the armbands) and the red tail lights.
"""
import json
import math
import os
import random

from .core import Canvas, save, fbm, bevel_box, ART
from . import palette as P


def _write(name, cv, anchors):
    save(cv, "line/" + name)
    anchors = dict(anchors, size=[cv.w, cv.h])
    with open(os.path.join(ART, "line", name + ".json"), "w") as f:
        json.dump(anchors, f, indent=1)


def _arch(cv, wx, wy, r, top_limit):
    """A dark wheel arch: the hole the wheel sits in."""
    for y in range(int(wy - r - 3), int(wy + r + 1)):
        for x in range(int(wx - r - 3), int(wx + r + 4)):
            d = math.hypot(x - wx, y - wy)
            if d < r + 3 and y < top_limit:
                cv.px(x, y, (4, 4, 5), 0.1)


def _panel(cv, x0, y0, x1, y1, n, base=0.5, grad=0.02, crease=None):
    """Flat matt bodywork: lit along the top, darker down the side, dusty."""
    for y in range(y0, y1):
        for x in range(x0, x1):
            v = base - (y - y0) * grad + (n(x, y) - 0.5) * 0.12
            if y == y0:
                v += 0.3
            if crease is not None and y == crease:
                v -= 0.18
            cv.px(x, y, P.LINE_PAINT.at(v, x, y), 0.8)


def _glass(cv, x0, y0, x1, y1, slant=0):
    for y in range(y0, y1):
        for x in range(x0 + (y1 - y) * slant // max(1, y1 - y0), x1):
            v = 0.25 + (0.4 if (x - x0) - (y - y0) * 1.3 < 4 else 0.0)
            cv.px(x, y, P.CAR_GLASS.at(v, x, y), 0.3)


# ---------------------------------------------------------------- the patrol
def patrol():
    """A boxy patrol 4x4, side on. 96x56: tall square cab, short bonnet, a
    spare wheel on the back door, roof bars, a whip aerial."""
    W, H = 96, 56
    cv = Canvas(W, H)
    n = fbm(301, 32)
    floor = H - 1
    r = 9
    wheels = [(20, floor - r, r), (74, floor - r, r)]
    sill = floor - 8
    # The bonnet and the lower body.
    _panel(cv, 4, 30, W - 3, sill, n, base=0.5, crease=37)
    # The cab and the rear box: one tall square block.
    _panel(cv, 4, 9, 64, 30, n, base=0.55)
    # Windows: the rear side window, the door window, the windscreen.
    _glass(cv, 9, 13, 26, 25)
    _glass(cv, 31, 13, 50, 25)
    _glass(cv, 54, 13, 63, 29, slant=3)
    # Pillars and seams.
    for x in (29, 52):
        for y in range(10, sill):
            cv.px(x, y, P.LINE_PAINT[1], 0.5)
    cv.rect(44, 33, 4, 1, P.CHROME[0], 0.9)                      # the door handle
    # The bonnet top, sloping a touch to the grille, and the bull bar.
    for x in range(64, W - 3):
        cv.px(x, 30, P.LINE_PAINT[4], 0.9)
    for y in range(28, sill + 2):
        cv.px(W - 2, y, P.STEEL[2], 0.9)
        cv.px(W - 1, y, P.STEEL[1], 0.9)
    for y in (31, 38, sill):
        cv.rect(W - 4, y, 4, 1, P.STEEL[3], 0.95)
    # The headlight (round, dead until the game lights it) and an indicator.
    cv.rect(W - 6, 32, 3, 3, P.LENS[1], 0.95)
    cv.px(W - 6, 32, P.LENS[2], 0.97)
    cv.rect(W - 6, 36, 2, 1, (70, 56, 30), 0.9)
    # The back: a spare wheel on the door, the tail light, a step.
    for y in range(14, 32):
        for x in range(0, 6):
            d = math.hypot(x - 5, y - 23)
            if d < 8:
                cv.px(x, y, P.TYRE.at(0.6 - d * 0.04, x, y), 0.6)
    cv.rect(3, 33, 2, 5, P.RED[0], 0.9)                           # the tail light (lit in game)
    cv.rect(2, sill, 8, 2, P.STEEL[1], 0.7)
    # Roof bars and the aerial.
    for x in range(6, 62):
        cv.px(x, 7, P.STEEL[2] if x % 9 else P.STEEL[3], 0.95)
    for x in (8, 34, 60):
        cv.px(x, 8, P.STEEL[2], 0.95)
    for y in range(0, 9):
        cv.px(7, y, P.STEEL[3], 0.97)
    # The line's mark on the door: a red stencil band.
    cv.rect(33, 41, 14, 2, P.RED[1], 0.85)
    # Arches (the wheels themselves are their own sprites).
    for wx, wy, wr in wheels:
        _arch(cv, wx, wy, wr, sill + 2)
    # Mud up the sills.
    rng = random.Random(302)
    for x in range(4, W - 4):
        for y in range(sill - 4, sill):
            if rng.random() < 0.25 * (y - sill + 5) / 5:
                cv.darken(x, y, 0.75)
    _write("patrol", cv, {"wheels": [list(w) for w in wheels], "head": [W - 5, 33], "tail": [3, 35]})


# ----------------------------------------------------------------- the truck
def truck():
    """The floodlight truck: a cab, a canvas-covered bed, and a mast with a
    floodlight on top. 156x96."""
    W, H = 156, 96
    cv = Canvas(W, H)
    n = fbm(311, 32)
    floor = H - 1
    r = 10
    wheels = [(28, floor - r, r), (50, floor - r, r), (130, floor - r, r)]
    chassis = floor - 12
    # The chassis rail, dark, under everything.
    cv.rect(6, chassis, W - 10, 4, P.STEEL[0], 0.5)
    # The cab: tall, flat-fronted.
    _panel(cv, 112, 46, W - 4, chassis, n, base=0.52, crease=70)
    _glass(cv, 117, 50, 136, 63)
    _glass(cv, 140, 50, W - 6, 66, slant=2)
    for y in range(47, chassis):
        cv.px(138, y, P.LINE_PAINT[1], 0.5)
    cv.rect(130, 70, 4, 1, P.CHROME[0], 0.9)
    cv.rect(118, 75, 16, 2, P.RED[1], 0.85)                       # the line's mark
    cv.rect(W - 6, 74, 3, 4, P.LENS[1], 0.95)                     # headlight
    cv.px(W - 6, 74, P.LENS[2], 0.97)
    cv.rect(W - 5, chassis - 2, 5, 3, P.STEEL[2], 0.9)            # the bumper
    cv.rect(W - 4, 47, 2, 14, P.STEEL[1], 0.8)                    # a mirror arm
    cv.rect(W - 3, 52, 3, 6, P.STEEL[2], 0.9)
    # The bed: a canvas tilt over hoops, roped down.
    for y in range(40, chassis):
        for x in range(6, 110):
            hoop = (x - 6) % 20 in (0, 1)
            v = 0.45 + (n(x * 0.6, y * 1.6) - 0.5) * 0.3 - (y - 40) * 0.004
            if y == 40:
                v += 0.25
            if hoop:
                v -= 0.15
            cv.px(x, y, P.TARP.at(v, x, y), 0.75)
    for x in range(6, 110):                                         # the sag between hoops
        if (x - 6) % 20 > 3 and 6 < (x - 6) % 20 < 16:
            cv.px(x, 40, P.TARP[0], 0.7)
    for y in range(chassis - 8, chassis):
        for x in range(6, 110):
            if (x // 3 + y) % 7 == 0:
                cv.px(x, y, P.TARP[0], 0.6)                         # ropes
    bevel_box(cv, 6, chassis - 3, 104, 3, P.LINE_PAINT, seed=312, base=0.4)   # the bed's side
    cv.rect(4, chassis - 10, 2, 6, P.RED[0], 0.9)                  # the tail light (lit in game)
    # The mast, up from the front of the bed, braced, and the lamp head.
    mx = 104
    for y in range(8, 41):
        cv.px(mx, y, P.STEEL[3], 0.95)
        cv.px(mx + 1, y, P.STEEL[1], 0.9)
    for i in range(14):                                             # the brace
        cv.px(mx - 2 - i // 2, 40 - i, P.STEEL[2], 0.9)
    bevel_box(cv, mx - 6, 2, 16, 8, P.STEEL, seed=313, base=0.55)   # the lamp housing
    cv.rect(mx + 9, 3, 2, 6, P.LENS[1], 0.97)                       # the lens, facing forward
    cv.px(mx + 9, 4, P.LENS[2], 0.98)
    for x in range(mx - 5, mx + 9, 3):
        cv.px(x, 1, P.STEEL[3], 0.97)                               # cooling fins
    for wx, wy, wr in wheels:
        _arch(cv, wx, wy, wr, chassis + 2)
    _write("truck", cv, {"wheels": [list(w) for w in wheels], "head": [W - 5, 75], "tail": [4, chassis - 7],
                         "flood": [mx + 10, 6]})


# ---------------------------------------------------------------- the wheels
def wheel(r):
    """A tyre and a hub with five studs, in 4 frames turning (hframes = 4)."""
    S = 2 * r + 2
    cv = Canvas(S * 4, S)
    c = r + 0.5
    for f in range(4):
        ox = f * S
        for y in range(S):
            for x in range(S):
                d = math.hypot(x - c, y - c)
                if d > r + 0.4:
                    continue
                col = P.TYRE.at(0.6 - (y - c) * 0.03, x, y)
                h = 0.55
                if d < r * 0.55:
                    col = P.LINE_PAINT.at(0.55 - d * 0.04, x, y)      # the steel wheel, painted
                    h = 0.7
                if d < 1.6:
                    col = P.STEEL[3]
                if r * 0.55 <= d < r * 0.55 + 1:
                    col = P.TYRE[0]
                cv.px(ox + x, y, col, h)
        for k in range(5):
            a = f * (math.tau / 5) / 4 + k * math.tau / 5
            sx, sy = c + math.cos(a) * r * 0.35, c + math.sin(a) * r * 0.35
            cv.px(ox + int(sx), int(sy), P.STEEL[4], 0.9)
        for k in range(6):                                          # tread blocks round the rim
            a = f * (math.tau / 6) / 4 + k * math.tau / 6
            cv.px(ox + int(c + math.cos(a) * (r - 0.6)), int(c + math.sin(a) * (r - 0.6)), P.TYRE[2], 0.6)
    save(cv, "line/wheel_%d" % r)


# ------------------------------------------------------------ the floodlight
def floodlight():
    """A floodlight stand for the checkpoint: a tripod, a telescoping pole, a
    twin lamp head angled down, a generator at its foot. 40x112."""
    W, H = 40, 112
    cv = Canvas(W, H)
    floor = H - 1
    px = 18
    # The generator: a box with a grille and a fuel cap.
    bevel_box(cv, 22, floor - 13, 17, 13, P.LINE_PAINT, seed=321, base=0.5)
    for y in range(floor - 10, floor - 3, 2):
        cv.rect(25, y, 8, 1, P.LINE_PAINT[0], 0.6)
    cv.px(36, floor - 14, P.STEEL[3], 0.9)
    cv.rect(26, floor - 3, 5, 2, P.RED[1], 0.85)                     # the stencil
    # The cable, looping on the ground to the pole.
    for x in range(px, 23):
        cv.px(x, floor - (1 if x % 3 else 0), P.TYRE[1], 0.4)
    # Tripod legs.
    hub = floor - 26
    for fx in (4, 32, px + 1):
        steps = 26
        for i in range(steps + 1):
            t = i / steps
            cv.px(int(round(px + (fx - px) * t)), int(round(hub + (floor - hub) * t)), P.STEEL[2], 0.8)
    # The pole, two sections.
    for y in range(18, hub + 1):
        cv.px(px, y, P.STEEL[3], 0.95)
        cv.px(px + 1, y, P.STEEL[1] if y < 60 else P.STEEL[2], 0.9)
    cv.rect(px - 1, 60, 4, 2, P.STEEL[4], 0.95)                      # the clamp
    # The lamp head: two square lamps on a bar, tipped down at the road.
    cv.rect(px - 12, 16, 26, 2, P.STEEL[2], 0.95)
    for lx in (px - 12, px + 3):
        bevel_box(cv, lx, 6, 11, 10, P.STEEL, seed=322 + lx, base=0.5)
        cv.rect(lx + 2, 13, 7, 2, P.LENS[1], 0.98)                   # the lens, underneath / front
        cv.px(lx + 3, 13, P.LENS[2], 0.99)
    _write("floodlight", cv, {"lens": [px, 14]})


# --------------------------------------------------------------- muzzle flash
def muzzle():
    """A muzzle flash, 2 frames (16x10 each): a star, then a smaller one.
    Drawn unshaded in game, so it lights itself."""
    cv = Canvas(32, 10)
    hot = (236, 232, 214)
    warm = (210, 186, 140)
    for f, s in enumerate((1.0, 0.6)):
        ox = f * 16
        for y in range(10):
            for x in range(16):
                dx, dy = x - 2, y - 4.5
                cone = dx >= 0 and abs(dy) < 1.2 + dx * 0.32 and dx < 13 * s
                spike = abs(dy) < 0.6 and dx < 15 * s
                cross = abs(dx - 2) < 0.6 and abs(dy) < 4.5 * s
                if cone or spike or cross:
                    near = math.hypot(dx * 0.5, dy) < 2.4 * s
                    cv.px(ox + x, y, hot if near else warm, 0.9)
    save(cv, "line/muzzle")


def build():
    patrol()
    truck()
    wheel(9)
    wheel(10)
    floodlight()
    muzzle()
