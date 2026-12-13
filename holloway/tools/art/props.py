"""Small props: things you pick up, throw, break or bleed.

  props/bottle    6x12  an empty bottle (pickup + the thing in flight)
  props/brick     10x6  half a brick (pickup + in flight)
  props/shards    4 frames of 4x4 glass bits (the burst when a bottle smashes)
  props/blood     3 frames of 12x4 splats on the floor. RED: the one loud colour
  props/drip      2x2 blood drop particle
  props/drawing   12x5  his drawing, lying on the road where it fell (ch2)
"""
import random

from .core import Canvas, save
from . import palette as P

GLASS = [(16, 26, 20), (28, 44, 34), (44, 64, 50), (78, 98, 84)]   # dark bottle green, muted


def bottle():
    cv = Canvas(6, 12)
    for y in range(4, 12):                              # body
        for x in range(1, 5):
            cv.px(x, y, GLASS[1] if x > 2 else GLASS[2], 0.8)
    for y in range(1, 4):                               # neck
        cv.px(2, y, GLASS[2], 0.9)
        cv.px(3, y, GLASS[1], 0.85)
    cv.px(2, 0, GLASS[3], 1.0)
    cv.px(3, 0, GLASS[2], 1.0)
    for y in range(5, 10):                              # the glint the light catches
        cv.px(2, y, GLASS[3] if y in (5, 6) else GLASS[2], 1.0)
    cv.rect(1, 7, 4, 3, (52, 50, 44), 0.75)             # a scraped label
    cv.px(4, 8, (38, 36, 32), 0.7)
    cv.outline(P.OUTLINE)
    save(cv, "props/bottle")


def brick():
    cv = Canvas(10, 6)
    rng = random.Random(5)
    for y in range(1, 5):
        for x in range(1, 9):
            v = 0.55 + rng.uniform(-0.15, 0.15) + (0.2 if y == 1 else 0) - (0.2 if y == 4 else 0)
            cv.px(x, y, P.BRICK.at(v, x, y), 0.85)
    for x in (7, 8):                                    # the broken end, mortar still on it
        cv.px(x, 1, P.MORTAR[2], 0.9)
        cv.px(8, 2, P.MORTAR[1], 0.8)
    cv.outline(P.OUTLINE)
    save(cv, "props/brick")


def shards():
    cv = Canvas(16, 4)
    pats = [[(0, 0), (1, 1), (2, 1)], [(1, 0), (1, 1), (2, 2), (3, 3)], [(0, 2), (1, 2), (2, 1)], [(1, 1), (2, 1)]]
    for i, pat in enumerate(pats):
        for j, (x, y) in enumerate(pat):
            cv.px(i * 4 + x, y, GLASS[3] if j == 0 else GLASS[2], 1.0)
    save(cv, "props/shards")


def blood():
    cv = Canvas(36, 4)
    rng = random.Random(11)
    for f in range(3):
        ox = f * 12
        w = 6 + f * 2
        cx = ox + 6
        for x in range(cx - w // 2, cx + w // 2):
            d = abs(x - cx) / (w / 2.0)
            cv.px(x, 2, P.RED[1] if d < 0.6 else P.RED[0], 0.3)
            if d < 0.7:
                cv.px(x, 3, P.RED[0], 0.25)
            if d < 0.35:
                cv.px(x, 1, P.RED[1], 0.35)
        for _ in range(2 + f):                          # spatter
            cv.px(ox + rng.randint(0, 11), rng.choice((1, 3)), P.RED[0], 0.3)
        cv.px(cx - 1, 2, P.RED[2], 0.4)                # the wet catch of light
    save(cv, "props/blood")


def drip():
    cv = Canvas(2, 2)
    cv.rect(0, 0, 2, 2, P.RED[1], 0.5)
    cv.px(0, 0, P.RED[2], 0.6)
    save(cv, "props/drip")


def drawing():
    """His drawing, face up on the road: a sheet seen at the road's slant (a
    sheared rectangle), the felt-tip marks the same as the one he held up
    (humans.py's "paper" item): two figures, a coat, the grass."""
    cv = Canvas(12, 5)
    paper, edge = (150, 146, 136), (118, 114, 106)
    for y in range(5):
        x0 = 2 - y // 2                                 # the far edge leans back
        cv.rect(x0, y, 9, 1, paper, 0.08)
        cv.px(x0, y, edge, 0.06)
        cv.px(x0 + 8, y, edge, 0.06)
    cv.rect(1, 4, 9, 1, edge, 0.06)                     # the near edge, curled
    cv.px(3, 1, (60, 66, 92), 0.1)                      # you
    cv.px(3, 2, (60, 66, 92), 0.1)
    cv.px(6, 1, (60, 66, 92), 0.1)                      # him
    cv.px(5, 2, (120, 40, 36), 0.1)                     # mum's work coat
    cv.rect(2, 3, 6, 1, (70, 96, 60), 0.1)              # the grass
    save(cv, "props/drawing")


def build():
    bottle()
    brick()
    shards()
    blood()
    drip()
    drawing()
