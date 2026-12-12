"""The foreground: dark shapes between the camera and the street, scrolling
faster than the world (Parallax2D, scroll_scale > 1) so they slide past
the lens. Near-black silhouettes, drawn unshaded in the game, with one
dithered rim along their tops so they read as things and not holes.

  fg/street_strip   1024x96  railings, privet hedges, a low wall, fence posts
  fg/garden_strip   1024x96  closeboard fence tops, shrubs, a gate post
  fg/lamppost       14x384   a lamp post passing right in front (unlit)
  fg/pole           10x384   a telegraph pole with a crossbar
  fg/country_strip  1024x96  out of town: verge tussocks, cow parsley gone to seed, a
                             sagging wire fence on leaning posts (moon rim)
  fg/hedge_strip    1024x96  the back lane in the fields: the hedge you're behind, thick
"""
import math
import random

from .core import Canvas, fbm, bayer, save
from . import palette as P

F = P.FOREGROUND
# The rim the light behind catches: warm sodium on the street, cold moon in
# the gardens (set per strip).
SODIUM_RIM = (F[2], F[3])
MOON_RIM = ((24, 28, 36), (46, 52, 64))
RIM = list(SODIUM_RIM)


# The countryside strips wrap: anything drawn past an edge comes round the
# other side, so the strip tiles (0 = off, as the town strips were drawn).
WRAP = [0]


def _fill(cv, x, y, rim):
    """A silhouette pixel; `rim` pixels (top edges) get the faint highlight."""
    if WRAP[0]:
        x %= WRAP[0]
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


def _tussock(cv, cx, base, h, w, rng):
    """A clump of rough grass: blades fanning out from the root."""
    for _ in range(w * 2):
        lean = rng.uniform(-1.2, 1.2)
        L = rng.randint(h // 2, h)
        for t in range(L):
            x = int(round(cx + rng.uniform(-w / 3, w / 3) * 0 + lean * t * 0.6))
            _fill(cv, x, base - t, t == L - 1)


def _parsley(cv, x, base, h):
    """Cow parsley gone to seed: a stalk and an umbrella of dry heads."""
    for y in range(base - h, base + 1):
        _fill(cv, x, y, False)
    for k in range(-4, 5):
        _fill(cv, x + k, base - h - (2 - abs(k) // 2), True)
        if k % 2 == 0:
            _fill(cv, x + k // 2, base - h + 1, False)


def country_strip():
    W, H = 1024, 96
    cv = Canvas(W, H)
    RIM[:] = MOON_RIM
    WRAP[0] = W
    rng = random.Random(320)
    b = H - 1
    tau = 2 * math.pi / W
    for x in range(W):                                               # the verge's lip
        top = b - 8 - int(4 * math.sin(x * tau * 3) + 3 * math.sin(x * tau * 18))
        for y in range(top, b + 1):
            _fill(cv, x, y, y == top)
    for _ in range(60):
        _tussock(cv, rng.randrange(W), b - 6, rng.randint(10, 30), rng.randint(4, 9), rng)
    for x in rng.sample(range(W), 9):
        _parsley(cv, x, b - 6, rng.randint(34, 52))
    S = W / 6.0                                                      # six fence bays to the strip
    for k in range(6):                                               # the fence: leaning posts, sagging wire
        px = 60 + int(round(k * S))
        lean = rng.choice((-1, 0, 1))
        for t in range(60):
            _fill(cv, px + (lean * t) // 20, b - t, t == 59)
            _fill(cv, px + 1 + (lean * t) // 20, b - t, False)
    for wy in (38, 50):
        for x in range(W):
            seg = ((x - 60) % W) % S
            y = b - wy + int(5 * math.sin(math.pi * seg / S))
            if bayer(x, y) < 0.35:
                _fill(cv, x, y, True)
    save(cv, "fg/country_strip")
    WRAP[0] = 0
    RIM[:] = SODIUM_RIM


def hedge_strip():
    W, H = 1024, 96
    cv = Canvas(W, H)
    RIM[:] = MOON_RIM
    WRAP[0] = W
    b = H - 1
    n = fbm(330, 1024)
    n2 = fbm(331, 256)
    for x in range(W):                                               # a long ragged top, no repeat in sight
        top = b - int(58 + 24 * n(x, 0) + 8 * n2(x * 2, 0) + 3 * n2(x * 9, 5))
        for y in range(top, b + 1):
            if y == top or (y == top + 1 and n2(x * 8, y * 8) > 0.55):
                _fill(cv, x, y, True)
            elif n2(x * 6, y * 6) > 0.22 or y > top + 3:
                _fill(cv, x, y, False)
    rng = random.Random(333)
    for _ in range(14):                                              # brambles arching out of it
        x0 = rng.randrange(W)
        r = rng.randint(10, 22)
        for t in range(40):
            a = math.pi * t / 40
            _fill(cv, int(x0 + r * math.cos(a) * 1.4), int(b - 50 - r * math.sin(a) * 0.6), t % 7 == 0)
    save(cv, "fg/hedge_strip")
    WRAP[0] = 0
    RIM[:] = SODIUM_RIM


def build():
    street_strip()
    garden_strip()
    lamppost()
    pole()
    country_strip()
    hedge_strip()
