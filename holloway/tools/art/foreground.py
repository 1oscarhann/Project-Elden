"""The foreground: dark shapes between the camera and the street, scrolling
faster than the world (Parallax2D, scroll_scale > 1) so they slide past
the lens. Near-black silhouettes, drawn unshaded in the game, with one
dithered rim along their tops so they read as things and not holes.

  fg/street_strip   1024x96  railings, privet hedges, a low wall, fence posts
  fg/garden_strip   1024x96  closeboard fence tops, shrubs, a gate post
  fg/lamppost       14x384   a lamp post passing right in front (unlit)
  fg/pole           10x384   a telegraph pole with a crossbar
"""
import random

from .core import Canvas, fbm, bayer, save
from . import palette as P

F = P.FOREGROUND
# The rim the light behind catches: warm sodium on the street, cold moon in
# the gardens (set per strip).
SODIUM_RIM = (F[2], F[3])
MOON_RIM = ((24, 28, 36), (46, 52, 64))
RIM = list(SODIUM_RIM)


def _fill(cv, x, y, rim):
    """A silhouette pixel; `rim` pixels (top edges) get the faint highlight."""
    if rim:
        cv.px(x, y, RIM[1] if bayer(x, y) < 0.15 else RIM[0], 0.5)
    else:
        cv.px(x, y, F[1] if bayer(x, y) < -0.2 else F[0], 0.5)


def _column(cv, x, top, bottom):
    for y in range(top, bottom):
        _fill(cv, x, y, y == top)


def _hedge(cv, x0, x1, base, lo, hi, seed):
    n = fbm(seed, 64)
    for x in range(x0, x1):
        top = base - int(lo + (hi - lo) * n(x * 1.5, 0))
        for y in range(top, base + 1):
            if y == top or (y == top + 1 and n(x * 4, y * 4) > 0.55):
                _fill(cv, x, y, True)
            elif n(x * 3, y * 3) > 0.25 or y > top + 3:
                _fill(cv, x, y, False)


def _railings(cv, x0, x1, base):
    for x in range(x0, x1):
        _fill(cv, x, base - 58, True)                                # top rail
        _fill(cv, x, base - 16, False)                               # bottom rail
        if (x - x0) % 8 == 0:
            _column(cv, x, base - 66, base + 1)                      # bars with spikes
            _fill(cv, x - 1, base - 64, False)
            _fill(cv, x + 1, base - 64, False)
    for x in range(x0 - 2, x1 + 2):
        for y in range(base - 12, base + 1):
            _fill(cv, x, y, y == base - 12)                          # the low wall it sits on


def _fence(cv, x0, x1, base, every=40, h=26):
    for x in range(x0, x1):
        top = base - h + (2 if (x // 6) % 2 else 0)                  # board tops, uneven
        for y in range(top, base + 1):
            _fill(cv, x, y, y == top or (y == top + 1 and bayer(x, y) < 0.0))
        if (x - x0) % every == 0:
            _column(cv, x, base - h - 8, base + 1)                   # posts stand proud
            _column(cv, x + 1, base - h - 8, base + 1)
            _fill(cv, x - 1, base - h - 8, True)
            _fill(cv, x + 2, base - h - 8, True)


def street_strip():
    W, H = 1024, 96
    cv = Canvas(W, H)
    b = H - 1
    _hedge(cv, 0, 230, b, 48, 70, 300)
    _railings(cv, 300, 470, b)
    _hedge(cv, 560, 760, b, 54, 78, 301)
    for x in range(840, 1000):                                       # a low wall, a fence post or two
        for y in range(b - 34, b + 1):
            _fill(cv, x, y, y == b - 34)
    for px in (850, 905, 990):
        _column(cv, px, b - 62, b + 1)
        _column(cv, px + 1, b - 62, b + 1)
    save(cv, "fg/street_strip")


def garden_strip():
    W, H = 1024, 96
    cv = Canvas(W, H)
    RIM[:] = MOON_RIM
    b = H - 1
    _fence(cv, 0, 280, b, h=58)
    _hedge(cv, 300, 470, b, 52, 76, 310)
    _fence(cv, 520, 700, b, every=36, h=54)
    _hedge(cv, 760, 900, b, 44, 64, 311)
    for px in (960, 961, 962):                                       # a gate post with a cap
        _column(cv, px, b - 78, b + 1)
    for x in range(958, 965):
        _fill(cv, x, b - 79, True)
    save(cv, "fg/garden_strip")
    RIM[:] = SODIUM_RIM


def lamppost():
    W, H = 14, 384
    cv = Canvas(W, H)
    for y in range(16, H):
        for x in range(4, 9):
            _fill(cv, x, y, x == 4 and y % 3 == 0)
    for x in range(3, 10):                                           # base collar
        for y in range(H - 30, H):
            _fill(cv, x, y, y == H - 30)
    for t in range(10):                                              # the neck, off the top
        _fill(cv, 6 + t // 2, 16 - t, True)
        _fill(cv, 7 + t // 2, 16 - t, False)
    for x in range(8, 14):
        for y in range(4, 8):
            _fill(cv, x, y, y == 4)
    save(cv, "fg/lamppost")


def pole():
    W, H = 10, 384
    cv = Canvas(W, H)
    for y in range(0, H):
        for x in range(3, 7):
            _fill(cv, x, y, x == 3 and y % 4 == 0)
    for x in range(0, W):                                            # crossbar + insulators
        _fill(cv, x, 10, True)
        _fill(cv, x, 11, False)
    for x in (0, 9):
        _fill(cv, x, 9, True)
    for y in range(120, 126):                                        # a step bolt or two
        _fill(cv, 7, y, y == 120)
    save(cv, "fg/pole")


def build():
    street_strip()
    garden_strip()
    lamppost()
    pole()
