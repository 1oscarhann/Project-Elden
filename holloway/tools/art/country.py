"""Out of town (chapter two): the bypass, the banks and hedges, the fields,
the lanes, the skies over them. Night by moonlight; dawn for beats a and c.

Street lane (floor y 0, pieces stand on it like the terraces do):
  country/bypass_ground   128x96  hard shoulder (you walk here), the carriageway, cat's eyes
  country/lane_ground     128x96  a country lane: patched tarmac, mud, the verge, a ditch
  country/track_ground    128x96  a farm track: two ruts and a grass strip, puddles
  country/yard_ground     128x96  a farmyard: concrete slabs, mud, straw
  country/bank            256x120 the bypass's cutting: grass bank, a wire fence, the hedge on top
  country/bank_path       256x120 the same, with a path worn up it and a gap at the top
  country/hedgerow        256x96  a hedge on a low earth bank (the lanes)
  country/hedgerow_gap    256x96  the same with a gateway: the field beyond (the gate goes in it)
  country/hedge_tree_a    168x176 an oak in the hedge, most of its leaves gone (foot at x 84)
  country/hedge_tree_b    168x176 a dead ash, ivy up the trunk
  country/gate            64x50   a galvanised five-bar gate on wooden posts
  country/armco           128x20  the steel crash barrier along the hard shoulder
  country/overpass        320x240 a bridge over the bypass: the deck, two piers, the dark under it
  country/road_sign       64x84   a route sign, arrows only (it's world art: no names on it)
  country/hill_crest      640x120 the top of the hill: short grass, a wind-bent thorn, a trig point
Back lane (floor y -1000):
  country/field_ground    128x48  the headland: trodden mud and a rut, stubble rows
  country/field_back      256x140 the field running back to a far hedge and its trees
Sky and far away (drawn unshaded, parallax):
  country/sky_night       320x220 clear and cold, a few stars, thin cloud
  country/sky_dawn        320x220 grey first light, a pale band low down
  country/moon            48x48   the disc and a dithered halo
  country/far_night       640x120 hills, hedge lines, pylons, a mast with its red light
  country/far_dawn        640x120 the same hills, paler in the morning haze
  country/far_camp        320x90  the line's camp on the horizon: a glow, the floods
  country/valley          640x220 the view from the hill: the camp lit up in the valley
  country/valley_dawn     640x220 the same at first light

Everything that tiles sideways uses periodic noise with the piece's width, and
wraps what it scatters (pxw), so the seams don't show.
"""
import math
import random

from .core import Canvas, Noise, Ramp, fbm, bayer, clamp, mix, bevel_box, save
from . import palette as P

# Wet tarmac catching cold light (headlights, the moon), and the near-black
# under things.
SHEEN = Ramp((22, 25, 30), (36, 41, 49), (56, 62, 74))
VOID = (4, 4, 5)


def pxw(cv, x, y, col, h=None):
    """A pixel that wraps sideways, for pieces that tile."""
    cv.px(x % cv.w, y, col, h)


def _tuft(cv, x, base, h, ramp, v0, lean=0, wrap=True, height=0.6):
    """One blade of grass, darker at the root, catching light at the tip."""
    for t in range(h):
        xx = x + (lean * t) // max(1, h)
        v = v0 + t / max(1, h) * 0.3
        (pxw if wrap else Canvas.px)(cv, xx, base - t, ramp.at(v, xx, base - t), height + t * 0.02)


def _rim(cv, x, y, rim=P.MOON_RIM, k=0.15):
    """The moon catching a top edge: sparse, dithered."""
    if bayer(x, y) < k:
        pxw(cv, x, y, rim[1] if bayer(x, y) < k - 0.25 else rim[0], 0.9)


def _hedge_mass(cv, x0, x1, top_of, bottom, seed, ramp=P.HEDGE, rim=True, wrap=True, stems=0):
    """A hedge: leaf clumps with dark holes, the top ragged, the moon on its
    upper edge. top_of(x) gives the top line; stems > 0 shows that many px of
    bare stems at the foot."""
    n = fbm(seed, cv.w)
    n2 = fbm(seed + 1, cv.w)
    f = pxw if wrap else Canvas.px
    srng = random.Random(seed + 9)
    stem_x = {x for x in range(x0, x1) if srng.random() < 0.14}
    for x in range(x0, x1):
        top = top_of(x)
        for y in range(top, bottom):
            d = y - top
            leaf = n(x * 4, y * 4) * 0.7 + n2(x * 8, y * 8) * 0.3
            if bottom - y <= stems:                              # bare stems at the foot, thinning out
                low = (bottom - y) / max(1, stems)
                if x in stem_x or (x - 1 in stem_x and bayer(x, y) < -0.2):
                    f(cv, x, y, ramp.at(0.18, x, y), 0.55)
                elif leaf > 0.48 + (1 - low) * 0.2:
                    f(cv, x, y, ramp.at(0.12 * low, x, y), 0.35)
                continue
            if d > 2 and leaf < 0.32:
                f(cv, x, y, ramp.at(0.0, x, y), 0.2)            # a hole into the dark middle
                continue
            v = 0.25 + (leaf - 0.5) * 0.9 - d * 0.006
            if d < 3:
                v += 0.25
            f(cv, x, y, ramp.at(v, x, y), 0.55 + leaf * 0.3)
            if rim and d < 2:
                _rim(cv, x, y, k=0.2)


# ------------------------------------------------------------------ grounds
def bypass_ground():
    """The bypass, side on. Top 13 rows: the hard shoulder (you walk on it),
    the solid edge line with its rumble ribs. Then the carriageway toward the
    camera (the jam stands in it), a lane line with cat's eyes, the far edge
    line, and the central reservation into the dark."""
    W, H = 128, 96
    cv = Canvas(W, H)
    n = fbm(21, 128)
    rng = random.Random(22)
    for y in range(H):
        for x in range(W):
            if y < 2:                                            # the concrete edge at the bank's foot
                col, h = P.CONCRETE.at(0.7 if y == 0 else 0.4, x, y), 0.9
            elif y < 13:                                         # the hard shoulder
                v = 0.48 + (n(x, y) - 0.5) * 0.3 - (y - 2) * 0.01
                h = 0.75
                if 9 <= y <= 10:                                 # the edge line, ribbed
                    col = P.ROAD_WHITE.at(0.35 + (n(x * 2, y) - 0.5) * 0.4 + (0.3 if x % 6 < 2 else 0), x, y)
                    h = 1.0 if x % 6 < 2 else 0.85
                    cv.px(x, y, col, h)
                    continue
                col = P.BYPASS.at(v, x, y)
            elif y < 72:                                         # the carriageway
                d = (y - 13) / 59.0
                v = 0.52 - d * 0.32 + (n(x * 2, y) - 0.5) * 0.28
                h = 0.5 + (n(x * 3, y * 3) - 0.5) * 0.3
                col = P.BYPASS.at(v, x, y)
                if n(x * 0.5, y * 4) > 0.64 and bayer(x, y) < 0.2:   # wet: streaks that catch light
                    col, h = SHEEN.at(0.25 + (1 - d) * 0.5, x, y), 0.2
                if 38 <= y <= 39 and (x % 64) < 24:              # the lane line, dashed
                    col, h = P.ROAD_WHITE.at(0.25 + (n(x, y) - 0.5) * 0.5, x, y), 0.85
                if 68 <= y <= 69:                                # the far edge line
                    col, h = P.ROAD_WHITE.at(0.15 + (n(x * 2, y) - 0.5) * 0.4, x, y), 0.8
            else:                                                # the reservation, then dark
                col = P.VERGE.at(0.25 - (y - 72) * 0.012 + (n(x * 3, y * 3) - 0.5) * 0.2, x, y)
                h = 0.5
                if y > 80:
                    col = P.VERGE.at(0.05, x, y) if bayer(x, y) < 0.1 else VOID
            cv.px(x, y, col, h)
    for x in (30, 94):                                           # cat's eyes in the lane line
        cv.rect(x, 39, 2, 1, P.ROAD_WHITE[2], 1.0)
        cv.px(x, 40, P.CONCRETE[0], 0.4)
    for _ in range(26):                                          # grit, glass on the shoulder
        cv.px(rng.randrange(W), rng.randrange(3, 12), P.BYPASS[4] if rng.random() < 0.5 else P.BYPASS[0], 0.7)
    save(cv, "country/bypass_ground")


def _verge(cv, y0, y1, n, rng, top_v=0.45):
    """Rough grass toward the camera, getting darker as it goes."""
    W = cv.w
    for y in range(y0, y1):
        for x in range(W):
            k = (y - y0) / max(1, y1 - y0)
            v = top_v - k * 0.3 + (n(x * 4, y * 4) - 0.5) * 0.3
            cv.px(x, y, P.VERGE.at(v, x, y), 0.45 + n(x * 6, y * 6) * 0.2)
    for _ in range(W * (y1 - y0) // 14):
        x = rng.randrange(W)
        y = rng.randrange(y0 + 2, y1)
        k = (y - y0) / max(1, y1 - y0)
        _tuft(cv, x, y, rng.randint(2, 5), P.VERGE, top_v - k * 0.3, rng.choice((-1, 0, 1)))


def lane_ground():
    """A country lane: old patched tarmac with mud washed over it, its edge
    crumbling into the verge, then a ditch."""
    W, H = 128, 96
    cv = Canvas(W, H)
    n = fbm(31, 128)
    rng = random.Random(32)
    for y in range(H):
        for x in range(W):
            if y < 13:
                v = 0.42 + (n(x * 2, y * 2) - 0.5) * 0.35
                col, h = P.BYPASS.at(v, x, y), 0.7
                if (x // 40) % 2 == 1 and 3 <= y <= 11 and 6 < x % 40 < 30:   # a patch, newer and darker
                    col = P.BYPASS.at(v - 0.12, x, y)
                    if y in (3, 11) or x % 40 in (7, 29):
                        col, h = P.BYPASS[0], 0.4
                if n(x * 3, y * 6) > 0.62:                      # mud washed across from the fields
                    col, h = P.MUD.at(0.4 + (n(x * 5, y * 5) - 0.5) * 0.6, x, y), 0.6
                if y == 0:
                    col, h = P.MUD.at(0.55, x, y), 0.9
                cv.px(x, y, col, h)
    for x in range(W):                                           # the crumbling edge
        for y in range(13, 16):
            if n(x * 7, y) > 0.35 + (y - 13) * 0.15:
                cv.px(x, y, P.BYPASS.at(0.3, x, y), 0.6)
            else:
                cv.px(x, y, P.MUD.at(0.3, x, y), 0.4)
    _verge(cv, 16, 56, n, rng)
    for y in range(56, 64):                                      # the ditch: black water, a little sky in it
        for x in range(W):
            col = VOID
            if n(x * 0.5, y * 6) > 0.6 and bayer(x, y) < 0.15:
                col = SHEEN.at(0.3, x, y)
            cv.px(x, y, col, 0.05)
    _verge(cv, 64, H, n, rng, top_v=0.2)
    for _ in range(18):                                          # reeds along the ditch
        x = rng.randrange(W)
        _tuft(cv, x, 58, rng.randint(6, 10), P.VERGE, 0.25, rng.choice((-2, -1, 1)))
    for _ in range(20):                                          # gravel
        cv.px(rng.randrange(W), rng.randrange(1, 12), P.CONCRETE[rng.randrange(2, 5)], 0.85)
    save(cv, "country/lane_ground")


def track_ground():
    """A farm track: two muddy ruts with a grass strip between, water standing
    in them (it catches the moon), stones pushed up."""
    W, H = 128, 96
    cv = Canvas(W, H)
    n = fbm(41, 128)
    rng = random.Random(42)
    for y in range(13):
        for x in range(W):
            rut = 2 <= y <= 5 or 8 <= y <= 11
            if y < 2:
                col, h = P.VERGE.at(0.4 + (n(x * 4, y) - 0.5) * 0.4, x, y), 0.6
            elif rut:
                lip = y in (2, 8)                                # the edge the tyre pushed up
                deep = y in (4, 10)
                v = 0.4 + (n(x * 3, y * 3) - 0.5) * 0.35 + (0.35 if lip else 0) - (0.3 if deep else 0)
                col, h = P.MUD.at(v, x, y), 0.85 if lip else 0.2 if deep else 0.5
                if y in (4, 10) and n(x * 0.8, y) > 0.6:         # a puddle in the rut
                    col, h = SHEEN.at(0.2 + bayer(x, y) * 0.4, x, y), 0.1
            else:
                col, h = P.VERGE.at(0.35 + (n(x * 5, y * 5) - 0.5) * 0.4, x, y), 0.65
            cv.px(x, y, col, h)
    for _ in range(24):                                          # the grass strip's tufts
        x = rng.randrange(W)
        _tuft(cv, x, 7, rng.randint(2, 4), P.VERGE, 0.35)
    for _ in range(14):
        x, y = rng.randrange(W), rng.choice((2, 5, 8, 11))
        cv.rect(x, y, 2, 1, P.DRYSTONE[rng.randrange(1, 4)], 0.9)
    _verge(cv, 13, 60, n, rng, top_v=0.4)
    _verge(cv, 60, H, n, rng, top_v=0.15)
    save(cv, "country/track_ground")


def yard_ground():
    """A farmyard: concrete slabs gone green at the joints, mud tracked
    across, straw blown into the corners, a drain."""
    W, H = 128, 96
    cv = Canvas(W, H)
    n = fbm(51, 128)
    rng = random.Random(52)
    for y in range(H):
        for x in range(W):
            d = y / H
            v = 0.5 - d * 0.35 + (n(x * 2, y * 2) - 0.5) * 0.25
            col, h = P.CONCRETE.at(v, x, y), 0.7
            if x % 64 == 0 or (y in (13, 40) and x % 64 > 1):
                col, h = P.VERGE.at(0.15, x, y), 0.2               # joints, moss in them
            m = n(x, y * 2) * 0.6 + n(x * 4 + 17, y * 5) * 0.4
            if m > 0.6 + y * 0.002:
                col, h = P.MUD.at(0.25 + (m - 0.6) * 1.5 + (n(x * 8, y * 8) - 0.5) * 0.3, x, y), 0.55
            if y == 0:
                col, h = P.CONCRETE.at(0.75, x, y), 0.9
            if y > 76:
                col = P.CONCRETE.at(0.05, x, y) if bayer(x, y) < 0.0 else VOID
            cv.px(x, y, col, h)
    for _ in range(70):                                          # straw
        x, y = rng.randrange(W), rng.randrange(1, 60)
        L = rng.randint(2, 4)
        for t in range(L):
            cv.px((x + t) % W, y + (t if rng.random() < 0.3 else 0) // 2, P.HAY.at(0.4 + rng.random() * 0.5, x, y), 0.8)
    cv.rect(96, 5, 10, 4, P.LAMP_METAL[0], 0.1)                  # the drain
    for x in range(96, 106, 2):
        cv.rect(x, 5, 1, 4, P.LAMP_METAL[2], 0.9)
    save(cv, "country/yard_ground")


def field_ground():
    """The back lane in the fields: the headland, trodden along the hedge, a
    tractor rut; then stubble rows toward the camera."""
    W, H = 128, 48
    cv = Canvas(W, H)
    n = fbm(61, 128)
    rng = random.Random(62)
    for y in range(H):
        for x in range(W):
            if y < 4:
                col, h = P.HEDGE.at(0.15 + (n(x * 4, y * 4) - 0.5) * 0.4, x, y), 0.5     # the hedge's foot
            elif y < 13:
                v = 0.45 + (n(x * 3, y * 3) - 0.5) * 0.4 - (y - 4) * 0.01
                col, h = P.MUD.at(v, x, y), 0.6
                if 9 <= y <= 11:
                    col, h = P.MUD.at(v - 0.2, x, y), 0.35           # the rut
                    if y == 10 and n(x, y) > 0.62:
                        col, h = SHEEN.at(0.2 + bayer(x, y) * 0.3, x, y), 0.1
                if y == 4:
                    col, h = P.MUD.at(0.7, x, y), 0.9
            else:
                k = (y - 13) / (H - 13)
                row = (y - 13) % 5
                v = 0.5 - k * 0.35 + (n(x * 4, y * 4) - 0.5) * 0.25
                col, h = P.STUBBLE.at(v - (0.25 if row == 4 else 0), x, y), 0.5 if row == 4 else 0.7
                if row < 3 and (x * 7 + y * 3) % 5 == 0:
                    col, h = P.STUBBLE.at(v + 0.25, x, y), 0.85      # stalks catching light
            cv.px(x, y, col, h)
    for _ in range(18):
        _tuft(cv, rng.randrange(W), 4, rng.randint(2, 5), P.VERGE, 0.3, rng.choice((-1, 1)))
    save(cv, "country/field_ground")


# ------------------------------------------------------------ banks, hedges
def bank(name, seed, path=False):
    """The bypass runs in a cutting: a grass bank up to a post-and-wire fence
    and the hedge along the top. path: a muddy way worn up it to a broken
    fence and a gap in the hedge (the way up to the fields)."""
    W, H = 256, 120
    cv = Canvas(W, H)
    n = fbm(seed, 256)
    n2 = fbm(seed + 2, 256)
    rng = random.Random(seed)
    gap = (148, 182) if path else None

    def top_of(x):
        return int(8 + 16 * n(x, 0) + 6 * n2(x * 3, 0))

    # The hedge (behind the fence).
    _hedge_mass(cv, 0, W, top_of, 58, seed + 5, stems=6)
    if gap:
        for x in range(gap[0], gap[1]):                          # the gap: dark field beyond
            edge = min(x - gap[0], gap[1] - 1 - x)
            for y in range(top_of(x) + max(0, 10 - edge * 2), 58):
                v = 0.06 + (y - 30) * 0.004
                cv.px(x, y, P.FIELD.at(v, x, y) if bayer(x, y) < 0.1 else VOID, 0.2)
    # The bank: wet grass, brambles, getting nearer (lighter) toward the foot.
    for y in range(52, 116):
        for x in range(W):
            k = (y - 52) / 64.0
            v = 0.3 + k * 0.25 + (n(x * 4, y * 4) - 0.5) * 0.3
            bram = n2(x * 2, y * 2)
            if bram > 0.66:                                      # bramble clumps: dark, knotted
                v = 0.12 + (n(x * 8, y * 8) - 0.5) * 0.3
                pxw(cv, x, y, P.HEDGE.at(v, x, y), 0.7)
                if bram < 0.69 and bayer(x, y) < -0.2:
                    pxw(cv, x, y - 1, P.HEDGE[2], 0.8)
                continue
            pxw(cv, x, y, P.VERGE.at(v, x, y), 0.5 + n(x * 6, y * 6) * 0.25)
    for _ in range(900):                                         # grass, longer near the foot
        x = rng.randrange(W)
        y = rng.randrange(54, 116)
        k = (y - 52) / 64.0
        _tuft(cv, x, y, rng.randint(2, 3 + int(k * 4)), P.VERGE, 0.25 + k * 0.25, rng.choice((-1, 0, 1)))
    # The fence: posts, three sagging wires.
    for x in range(W):
        sag = int(round(2 * math.sin(math.pi * ((x - 10) % 64) / 64.0)))
        for wy in (46, 53, 60):
            if gap and gap[0] - 4 < x < gap[1] + 4:
                continue
            pxw(cv, x, wy + sag, P.TIN.at(0.35 if bayer(x, wy) < 0.2 else 0.15, x, wy), 0.8)
    for px_ in range(10, W, 64):
        lean = 0
        if gap and gap[0] - 20 < px_ < gap[1] + 20:
            lean = 3                                             # pushed over
        for t in range(26):
            y = 66 - t
            for k in range(3):
                pxw(cv, px_ + k + (lean * t) // 26, y, P.FENCE_WOOD.at(0.25 + k * 0.2, px_ + k, y), 0.85)
        _rim(cv, px_ + 1 + lean, 40, k=0.5)
    if gap:                                                      # cut wires hanging down
        for x0, d in ((gap[0] - 4, -1), (gap[1] + 3, 1)):
            for t in range(10):
                cv.px(x0 - d * (t // 3), 53 + t, P.TIN[1], 0.7)
    # The path: trodden mud up the bank, footholds.
    if path:
        for i in range(140):
            t = i / 139.0
            cx = int(70 + t * 92 + 6 * math.sin(t * 6.0))
            cy = int(115 - t * 60)
            for dx in range(-5, 6):
                for dy in range(0, 3):
                    v = 0.4 + (n(cx * 3 + dx, cy * 3 + dy) - 0.5) * 0.5 - abs(dx) * 0.04
                    cv.px(cx + dx, cy + dy, P.MUD.at(v, cx + dx, cy + dy), 0.4)
            if i % 18 == 0:
                cv.rect(cx - 2, cy + 1, 4, 1, P.MUD[0], 0.2)     # a step kicked in
    # The drainage channel at the foot.
    for y in range(116, H):
        for x in range(W):
            col = P.CONCRETE.at(0.65 if y == 116 else 0.25 - (y - 117) * 0.06, x, y)
            if y > 117 and n(x, y * 4) > 0.6:
                col = SHEEN.at(0.2, x, y)
            cv.px(x, y, col, 0.9 if y == 116 else 0.3)
    # Snagged on the fence: a carrier bag, pale. Somebody's sock.
    bx = 10 + 64 * 2 + 20
    for (dx, dy) in ((0, 0), (1, 0), (2, 1), (1, 1), (0, 1), (3, 2), (1, 2), (2, 2)):
        cv.px(bx + dx, 52 + dy, P.PAPER[0], 0.7)
    save(cv, "country/" + name)


def hedgerow(name, seed, gap=False):
    """A hedge on a low earth bank, along a lane. gap: a gateway (56 px) in the
    middle with the field running away beyond it; the gate stands in it."""
    W, H = 256, 96
    cv = Canvas(W, H)
    n = fbm(seed, 256)
    n2 = fbm(seed + 2, 256)
    rng = random.Random(seed)
    g0, g1 = 100, 156

    def top_of(x):
        return int(10 + 22 * n(x, 0) + 7 * n2(x * 4, 0) + 3 * n(x * 16, 3))

    _hedge_mass(cv, 0, W, top_of, 86, seed + 5, stems=10)
    if gap:
        # Cut back either side: the edges ragged, leaning in over the gateway.
        def edge_of(x, y):
            jl = int(7 * n(g0 * 3, y * 9) + 3 * n2(y * 7, 1))
            jr = int(7 * n(g1 * 3, y * 9 + 40) + 3 * n2(y * 7, 9))
            lean = 5 if y < 30 else 0
            return g0 + jl - lean <= x < g1 - jr + lean
        for x in range(g0 - 8, g1 + 8):
            for y in range(0, 86):
                if edge_of(x, y):
                    cv.c[y][x] = None
        # The field beyond, through the gateway: rows running away to a far hedge.
        for x in range(g0 - 8, g1 + 8):
            far = 38 + int(4 * n(x * 6, 7))
            for y in range(far, 86):
                if cv.c[y][x] is not None:
                    continue
                k = (y - far) / (86.0 - far)
                row = (k * k * 22) % 1.0 < 0.3
                v = 0.03 + k * 0.2 - (0.06 if row else 0) + (n(x * 5, y * 5) - 0.5) * 0.1
                cv.px(x, y, P.STUBBLE.at(v, x, y), 0.4)
            for y in range(far - 6 - int(5 * n2(x * 5, 2)), far):  # the far hedge, low and dark
                if cv.c[y][x] is None:
                    cv.px(x, y, P.HEDGE.at(0.08, x, y), 0.3)
        for x in range(g0, g1):                                  # the mud in the gateway, rutted
            for y in range(80, 86):
                cv.px(x, y, P.MUD.at(0.35 + (n(x * 4, y * 4) - 0.5) * 0.5 - (0.2 if y == 83 else 0), x, y), 0.4)
    # The earth bank under it: roots, grass, a stone or two.
    for y in range(84, H):
        for x in range(W):
            if gap and g0 <= x < g1:
                cv.px(x, y, P.MUD.at(0.3 + (n(x * 4, y * 4) - 0.5) * 0.4, x, y), 0.4)
                continue
            v = 0.25 + (y - 84) * 0.02 + (n(x * 4, y * 4) - 0.5) * 0.3
            col = P.VERGE.at(v, x, y) if n(x * 3, y * 3) > 0.4 else P.MUD.at(v, x, y)
            cv.px(x, y, col, 0.6)
    for _ in range(260):
        x = rng.randrange(W)
        if gap and g0 - 2 <= x < g1 + 2:
            continue
        _tuft(cv, x, rng.randrange(86, H), rng.randint(2, 6), P.VERGE, 0.3, rng.choice((-1, 0, 1)))
    save(cv, "country/" + name)


def _tree(cv, x, y, seed, trunk, width, depth=6, wind=0.0, spread=0.55, shrink=0.72):
    """A bare tree from its foot at (x, y): a trunk, limbs splitting into
    finer and finer twigs, a fuzz of twigs at the tips. wind > 0 combs it all
    to the right. Lit from the upper left (the moon). Returns the tips."""
    rng = random.Random(seed)
    n = fbm(seed, 64)
    tips = []

    def seg(x, y, ang, length, w, d):
        a = ang
        steps = max(2, int(length))
        for i in range(steps):
            t = i / steps
            ww = max(1.0, w * (1 - t * 0.35))
            a = ang + math.sin(i * 0.4 + d * 1.7) * 0.05
            x += math.cos(a)
            y += math.sin(a)
            r = ww / 2.0
            k0 = int(math.floor(-r + 0.5))
            for k in range(k0, max(k0 + 1, int(math.floor(r + 0.5)))):
                px_ = int(round(x - k * math.sin(a)))
                py_ = int(round(y + k * math.cos(a)))
                lit = k == k0 and ww > 1.5 and a < -0.4
                v = 0.42 if lit else 0.1 + (n(px_ * 3, py_ * 3) - 0.5) * 0.25
                cv.px(px_, py_, P.DRYSTONE.at(v, px_, py_), 0.8 if lit else 0.6)
        if d <= 0 or length < 3:
            tips.append((int(x), int(y)))
            for _ in range(rng.randint(2, 4)):                   # the twigs: a fuzz, not lines
                ta = a + rng.uniform(-0.9, 0.9)
                tx, ty = x, y
                for _ in range(rng.randint(2, 5)):
                    tx += math.cos(ta)
                    ty += math.sin(ta)
                    if bayer(int(tx), int(ty)) < 0.3:
                        cv.px(int(round(tx)), int(round(ty)), P.DRYSTONE.at(0.12, int(tx), int(ty)), 0.5)
            return
        kids = rng.choice((2, 2, 3))
        for j in range(kids):
            off = (j - (kids - 1) / 2.0) * spread * 2.0 / (kids - 1)
            na = a + off + rng.uniform(-0.2, 0.2)
            na = na * 0.85 + (-math.pi / 2) * 0.15 + wind * 0.22    # pulled up; combed by the wind
            seg(x, y, na, length * rng.uniform(shrink - 0.08, shrink + 0.06), max(1.0, w * rng.uniform(0.55, 0.72)),
                d - 1)

    seg(float(x), float(y), -math.pi / 2 + wind * 0.35 + rng.uniform(-0.05, 0.05), trunk, width, depth)
    return tips


def _clumps(cv, tips, seed, ramp, chance, rmin, rmax, warm=0.0, squash=1.3):
    """Leaf clumps round some of a tree's tips, lit on top."""
    rng = random.Random(seed)
    n = fbm(seed, 64)
    for tx, ty in tips:
        if rng.random() > chance:
            continue
        r = rng.randint(rmin, rmax)
        for y in range(ty - r, ty + r):
            for x in range(tx - r, tx + r):
                d = math.hypot(x - tx, (y - ty) * squash)
                if d < r and n(x * 6, y * 6) > 0.32:
                    upper = (x - tx) * 0.5 + (y - ty) < -r * 0.35
                    v = 0.22 + (0.32 if upper else 0) + (n(x * 9, y * 9) - 0.5) * 0.3
                    col = P.HAY.at(v * 0.7, x, y) if warm and n(x * 3, y * 3) < warm else ramp.at(v, x, y)
                    cv.px(x, y, col, 0.6 + (0.2 if upper else 0))


def hedge_tree(name, seed, dead=False):
    """A tree grown up out of the hedge. The oak keeps clumps of leaves gone
    brown and grey; the dead ash is bare and upright, ivy up its trunk."""
    W, H = 168, 176
    cv = Canvas(W, H)
    n = fbm(seed, 64)
    c = W // 2
    if dead:
        _tree(cv, c, 175, seed, 58, 6, depth=6, spread=0.4, shrink=0.7)
        for y in range(108, 176):                                # ivy up the trunk, spilling off it
            for x in range(c - 10, c + 11):
                if n(x * 5, y * 5) > 0.45 and (cv.get(x, y) is not None or (n(x * 7, y * 7) > 0.66 and abs(x - c) < 7)):
                    cv.px(x, y, P.HEDGE.at(0.15 + (n(x * 9, y * 9) - 0.5) * 0.6, x, y), 0.7)
    else:
        tips = _tree(cv, c, 175, seed, 54, 8, depth=6, spread=0.48, shrink=0.7)
        _clumps(cv, tips, seed + 1, P.HEDGE, 0.45, 3, 6, warm=0.45)
    save(cv, "country/" + name)


def gate():
    """A galvanised five-bar gate between two wooden posts. Transparent
    between the bars: the field shows through."""
    W, H = 64, 50
    cv = Canvas(W, H)
    for x0 in (1, 57):                                           # the posts
        for y in range(4, H):
            for k in range(6):
                v = 0.2 + k * 0.08 - (0.1 if y % 11 == 0 else 0)
                cv.px(x0 + k, y, P.FENCE_WOOD.at(v, x0 + k, y), 0.85)
        cv.rect(x0, 4, 6, 1, P.FENCE_WOOD[3], 0.95)
        _rim(cv, x0 + 1, 4, k=0.5)
    for i in range(5):                                           # the bars
        y = 12 + i * 8
        for x in range(8, 56):
            cv.px(x, y, P.TIN.at(0.6, x, y), 0.95)
            cv.px(x, y + 1, P.TIN.at(0.25, x, y), 0.8)
    for y in range(10, 46):                                      # the uprights at each end, the middle
        for x in (8, 9, 54, 55, 31):
            cv.px(x, y, P.TIN.at(0.5 if x in (8, 54, 31) else 0.25, x, y), 0.9)
    for t in range(46):                                          # the diagonal brace
        x = 9 + t
        y = 45 - int(t * 33 / 46)
        cv.px(x, y, P.TIN.at(0.5, x, y), 0.9)
    for x, y in ((6, 14), (6, 38)):                              # hinges, the latch
        cv.rect(x, y, 3, 2, P.LAMP_METAL[2], 0.95)
    cv.rect(55, 22, 3, 3, P.LAMP_METAL[3], 0.95)
    cv.px(53, 13, P.RUST[2], 0.8)                                # rust where the paint's gone
    cv.px(20, 29, P.RUST[1], 0.8)
    save(cv, "country/gate")


def armco():
    """The crash barrier: a W-section steel rail on posts, 128 wide, tiling.
    Dull, dented, a reflector every post."""
    W, H = 128, 20
    cv = Canvas(W, H)
    n = fbm(71, 128)
    for x in range(W):
        for y in range(2, 10):                                   # the rail: two ridges
            prof = [0.75, 0.55, 0.3, 0.45, 0.7, 0.5, 0.25, 0.15][y - 2]
            v = prof + (n(x * 2, y) - 0.5) * 0.15
            if 60 < x < 70 and y > 4:
                v -= 0.2                                         # a dent
            cv.px(x, y, P.TIN.at(v, x, y), 0.95 - (y - 2) * 0.04)
    for px_ in range(14, W, 64):
        for y in range(10, H):
            for k in range(4):
                cv.px(px_ + k, y, P.TIN.at(0.2 + k * 0.1, px_ + k, y), 0.8)
        cv.rect(px_ + 1, 4, 2, 2, P.ROAD_WHITE[1], 1.0)          # a reflector
    save(cv, "country/armco")


def overpass():
    """A bridge over the bypass, its side face toward you: the deck with its
    parapet and a dead lamp, two board-marked piers, and the dark under it
    (the far abutment in shadow). You walk under it, between the piers."""
    W, H = 320, 240
    cv = Canvas(W, H)
    n = fbm(81, 128)
    rng = random.Random(82)
    # The dark under the deck: the far abutment wall in shadow, blacker up
    # under the soffit, its board marks barely there.
    for y in range(78, H):
        for x in range(46, W - 46):
            up = clamp(1 - (y - 78) / 50.0)
            v = 0.08 + (n(x * 2, y * 2) - 0.5) * 0.1 + clamp((y - 196) / 44.0) * 0.1
            if (y - 78) % 9 == 0:
                v -= 0.06
            col = P.CONCRETE.at(v, x, y, dither=0.35)
            if bayer(x, y) < up * 1.2 - 0.5:
                col = VOID
            cv.px(x, y, col, 0.3)
    for i in range(8):                                           # damp streaks down it
        x = rng.randrange(60, W - 60)
        for y in range(rng.randrange(100, 140), rng.randrange(170, 236)):
            if bayer(x, y) < 0.1:
                cv.px(x, y, P.CONCRETE_STAIN[0], 0.2)
    # The soffit: the deck's underside going away from you, into black.
    for y in range(70, 82):
        for x in range(30, W - 30):
            v = 0.3 - (y - 70) * 0.03
            cv.px(x, y, P.CONCRETE.at(v, x, y), 0.4)
    # The deck's face, the parapet, a steel rail on top.
    for y in range(36, 70):
        for x in range(0, W):
            v = 0.45 + (n(x, y * 2) - 0.5) * 0.18 - (y - 36) * 0.004
            if y in (36, 37):
                v += 0.25
            if y == 52:
                v -= 0.2                                         # the joint between parapet and beam
            if x % 80 == 0:
                v -= 0.15
            cv.px(x, y, P.CONCRETE.at(v, x, y), 0.9 if y < 52 else 0.8)
    for bx in (34, 41, 278, 285, 160):                          # rust run from the bearings and a drain
        L = rng.randrange(8, 17)
        for y in range(54, 54 + L):
            for x in (bx, bx + 1):
                if bayer(x, y) < 0.35 - (y - 54) / L * 0.5:
                    cv.px(x, y, P.RUST[1] if y < 58 else P.RUST[0], 0.6)
    for x in range(W):                                           # the rail
        cv.px(x, 30, P.TIN[3], 0.95)
        cv.px(x, 31, P.TIN[1], 0.8)
        if x % 24 == 3:
            for y in range(31, 36):
                cv.px(x, y, P.TIN[2], 0.9)
        _rim(cv, x, 30, k=0.3)
    # A lamp on the bridge, dead: the column, the arm, an empty lantern.
    for y in range(0, 30):
        for x in (214, 215):
            cv.px(x, y, P.LAMP_METAL.at(0.5 if x == 214 else 0.25, x, y), 0.9)
    for x in range(214, 236):
        cv.px(x, 2, P.LAMP_METAL[3], 0.9)
    cv.rect(230, 3, 9, 3, P.LAMP_METAL[2], 0.9)
    # The piers: board-marked concrete, stains running down from the deck.
    for x0 in (16, W - 56):
        for y in range(82, H):
            for x in range(x0, x0 + 40):
                v = 0.42 + (n(x * 2, y) - 0.5) * 0.2
                if (y - 82) % 7 == 0:
                    v -= 0.12                                    # the shuttering boards
                if x == x0:
                    v += 0.2
                elif x >= x0 + 37:
                    v -= 0.25
                if n(x * 4, 0) > 0.6 and bayer(x, y) < 0.25 - (y - 82) * 0.002:
                    v -= 0.2                                     # water stains
                cv.px(x, y, P.CONCRETE.at(v, x, y), 0.9)
        for y in range(70, 82):                                  # the bearing shelf
            for x in range(x0 - 4, x0 + 44):
                cv.px(x, y, P.CONCRETE.at(0.55 if y == 70 else 0.3, x, y), 0.9)
        for y in range(H - 10, H):                               # the plinth, dirt banked against it
            for x in range(x0 - 3, x0 + 43):
                cv.px(x, y, P.CONCRETE.at(0.25 - (y - H + 10) * 0.02, x, y), 0.85)
    # An old tag on the right pier: loops nobody can read, near black.
    tx, ty = W - 50, 160
    for t in range(90):
        a = t * 0.35
        x = int(tx + t * 0.32 + 3 * math.cos(a))
        y = int(ty + 5 * math.sin(a) - (t % 30) * 0.1)
        cv.px(x, y, P.SPRAY_BLACK[1], 0.85)
    save(cv, "country/overpass")


def road_sign():
    """A route sign on two posts: a muted green panel, a white border, and
    the junction as arrows (a roundabout, the way out of town). No words."""
    W, H = 64, 84
    cv = Canvas(W, H)
    for x0 in (14, 46):                                          # posts
        for y in range(30, H):
            cv.px(x0, y, P.TIN[3], 0.95)
            cv.px(x0 + 1, y, P.TIN[1], 0.8)
    for y in range(0, 38):
        for x in range(2, 62):
            v = 0.5 + (bayer(x, y) * 0.1)
            edge = x in (2, 61) or y in (0, 37)
            cv.px(x, y, P.SIGN_GREEN[0] if edge else P.SIGN_GREEN.at(v, x, y), 0.85)
            if x in (4, 59) and 2 <= y <= 35 or y in (2, 35) and 4 <= x <= 59:
                cv.px(x, y, P.ROAD_WHITE[1], 0.95)
    white = P.ROAD_WHITE[2]
    for y in range(8, 33):                                       # the main road: straight up
        cv.rect(31, y, 3, 1, white, 0.95)
    for k in range(5):                                           # its arrowhead
        cv.rect(32 - k, 8 + k, 1 + 2 * k, 1, white, 0.95)
    for a in range(0, 360, 10):                                  # the roundabout
        x = 32 + int(round(6 * math.cos(math.radians(a))))
        y = 22 + int(round(5 * math.sin(math.radians(a))))
        cv.px(x, y, white, 0.95)
    for x in range(38, 54):                                      # off to the right
        cv.px(x, 22, white, 0.95)
        cv.px(x, 23, white, 0.95)
    for k in range(4):
        cv.rect(53 - k, 19 + k, 1, 7 - 2 * k, white, 0.95)
    for x in range(12, 26):                                      # and left: blocked, a red bar over it
        cv.px(x, 22, white, 0.95)
        cv.px(x, 23, white, 0.95)
    cv.rect(17, 18, 3, 10, P.RED[1], 0.95)                       # taped over by the line
    for x in range(2, 62):                                       # dirt on the bottom edge
        if bayer(x, 36) < 0.2:
            cv.darken(x, 36, 0.7)
    save(cv, "country/road_sign")


def hill_crest():
    """The top of the hill, where chapter two ends: short grass blown flat, a
    hawthorn bent by the wind, a concrete trig point."""
    W, H = 640, 120
    cv = Canvas(W, H)
    n = fbm(91, 640)
    rng = random.Random(92)

    def top_of(x):
        return int(72 - 12 * math.cos((x - 330) / 330.0 * math.pi * 0.5) + 4 * n(x, 0))

    for x in range(W):
        t = top_of(x)
        for y in range(t, H):
            k = (y - t) / max(1, H - t)
            v = 0.35 + k * 0.2 + (n(x * 4, y * 4) - 0.5) * 0.3
            cv.px(x, y, P.VERGE.at(v, x, y), 0.55)
            if y == t:
                _rim(cv, x, y, k=0.35)
    for _ in range(800):
        x = rng.randrange(W)
        t = top_of(x)
        _tuft(cv, x, rng.randrange(t + 1, H), rng.randint(2, 3), P.VERGE, 0.35, 2, wrap=False)
    # The thorn: leaning hard with the wind, its crown streaming off it.
    bx = 200
    tips = _tree(cv, bx, top_of(bx) + 1, 93, 20, 4, depth=5, wind=1.6, spread=0.5, shrink=0.74)
    _clumps(cv, tips, 94, P.HEDGE, 0.8, 3, 5, squash=1.6)
    # The trig point.
    tx = 452
    ty = top_of(tx)
    for y in range(ty - 24, ty + 2):
        w = 10 - (ty - y) // 8
        for x in range(tx - w // 2, tx + w - w // 2):
            v = 0.55 - (x - tx + w // 2) * 0.05 + (n(x * 3, y * 3) - 0.5) * 0.2
            cv.px(x, y, P.CONCRETE.at(v, x, y), 0.9)
    cv.rect(tx - 2, ty - 26, 5, 2, P.LAMP_METAL[2], 0.95)        # the brass plate gone dull
    _rim(cv, tx - 3, ty - 24, k=0.6)
    save(cv, "country/hill_crest")


# -------------------------------------------------------------- the fields
def field_back():
    """The back lane's backdrop: the field running away from the headland to
    a far hedge with a few trees in it. Rows close up as they go back."""
    W, H = 256, 140
    cv = Canvas(W, H)
    n = fbm(101, 256)
    n2 = fbm(102, 256)
    for y in range(40, H):
        for x in range(W):
            k = (y - 40) / (H - 40)
            row = (k * k * 40) % 1.0
            v = 0.12 + k * 0.32 + (n(x * 4, y * 4) - 0.5) * 0.15
            if row < 0.25:
                v -= 0.1
            cv.px(x, y, P.STUBBLE.at(v, x, y), 0.45 + k * 0.2)

    def top_of(x):
        t = int(34 + 5 * n(x, 0) + 3 * n2(x * 4, 0))
        for c, r, lift in ((40, 14, 6), (58, 9, 4), (150, 19, 8), (212, 12, 5)):   # trees in the far hedge
            d = abs(((x - c + W // 2) % W) - W // 2)
            if d < r:
                crown = int(math.sqrt(r * r - d * d) * 1.05 + lift + 3 * n(x * 8, 5))
                t = min(t, 34 - crown)
        return t

    _hedge_mass(cv, 0, W, top_of, 44, 103, ramp=Ramp(*P.HEDGE.cols[:3]), stems=0)
    save(cv, "country/field_back")


# ---------------------------------------------------------------- the sky
def sky_night():
    """Away from the town's glow: deep and clear, a few stars, thin cloud.
    Drawn unshaded in game (the moon's a separate sprite)."""
    W, H = 320, 220
    cv = Canvas(W, H)
    n = fbm(111, 320)
    n2 = fbm(112, 160)
    rng = random.Random(113)
    for y in range(H):
        for x in range(W):
            k = y / (H - 1)
            c = P.COUNTRY_SKY.at(0.05 + k * 0.9, x, y, dither=0.9)
            cl = n(x * 0.6, y * 3.0) * 0.7 + n2(x * 1.3, y * 4) * 0.3
            if cl > 0.56 and k > 0.25:
                c = mix(c, P.MOON_RIM[0], clamp((cl - 0.56) * 2.2) * 0.35)
            if k > 0.8:
                c = mix(c, (22, 25, 31), (k - 0.8) * 2.0 * 0.5)
            cv.px(x, y, c, 0.5)
    for _ in range(120):                                         # stars, most of them faint
        x, y = rng.randrange(W), rng.randrange(int(H * 0.72))
        b = rng.random()
        cv.px(x, y, P.STAR[2] if b > 0.93 else P.STAR[1] if b > 0.7 else P.STAR[0], 0.5)
    save(cv, "country/sky_night")


def sky_dawn():
    """Grey first light: no sun, a pale band along the bottom, long flat
    cloud. Still dark up top: it's barely morning."""
    W, H = 320, 220
    cv = Canvas(W, H)
    n = fbm(121, 320)
    n2 = fbm(122, 160)
    for y in range(H):
        for x in range(W):
            k = y / (H - 1)
            c = P.DAWN_SKY.at(0.02 + k ** 1.6 * 0.95, x, y, dither=0.9)
            band = n(x * 0.5, y * 5.0) * 0.7 + n2(x * 1.2, y * 6) * 0.3
            if band > 0.55 and 0.15 < k < 0.85:                  # stratus: flat, darker underneath
                c = mix(c, P.DAWN_SKY[1], clamp((band - 0.55) * 2.0) * 0.6)
            if k > 0.86:                                         # the barest warmth at the horizon
                c = mix(c, (104, 98, 92), (k - 0.86) * 2.4 * 0.4)
            cv.px(x, y, c, 0.5)
    save(cv, "country/sky_dawn")


def moon():
    """The moon: a cold disc with its seas, a dithered halo round it."""
    W = H = 48
    cv = Canvas(W, H)
    n = fbm(131, 32)
    c = 23.5
    for y in range(H):
        for x in range(W):
            d = math.hypot(x - c, y - c)
            if d < 8.5:
                v = 0.75 - (n(x * 3, y * 3) - 0.5) * 0.9 - (d / 8.5) * 0.25
                if (x - c) + (y - c) > 6:
                    v -= 0.2                                     # a sliver in shadow
                cv.px(x, y, P.MOON.at(v, x, y), 0.5)
            elif d < 22:
                k = 1 - (d - 8.5) / 13.5
                if bayer(x, y) < k * k * 0.9 - 0.45:
                    cv.px(x, y, P.MOON_RIM[1] if k > 0.6 else P.MOON_RIM[0], 0.5)
    save(cv, "country/moon")


def _hills(seed, W):
    """Hill tops for the far layer, tiling: two ranges, the near one higher,
    hedge lines and trees as bumps."""
    n = fbm(seed, W)
    n2 = fbm(seed + 1, W)
    far = [int(58 + 14 * n(x, 0) + 6 * n2(x * 3, 0)) for x in range(W)]
    near = [int(76 + 18 * n2(x, 40) + 4 * n(x * 5, 9)) for x in range(W)]
    rng = random.Random(seed)
    for _ in range(44):                                          # trees along the near range
        c = rng.randrange(W)
        r = rng.randint(2, 5)
        for dx in range(-r, r + 1):
            x = (c + dx) % W
            near[x] = min(near[x], near[c] - int(math.sqrt(max(0, r * r - dx * dx)) * 1.1))
    return far, near


def far_layer(name, ramp, rim):
    """Hills under the sky, hedge lines across them, a line of pylons, a
    mast on the far ridge with its red light still on. 640 wide, tiling."""
    W, H = 640, 120
    cv = Canvas(W, H)
    far, near = _hills(141, W)
    n = fbm(143, W)
    for x in range(W):
        for y in range(far[x], H):
            cv.px(x, y, ramp.at(0.55 + (y - far[x]) * 0.002, x, y), 0.4)
            if y == far[x] and rim is not None and bayer(x, y) < 0.1:
                cv.px(x, y, rim, 0.4)
        for y in range(near[x], H):
            v = 0.2 + (n(x * 6, y * 6) - 0.5) * 0.15
            if (y - near[x]) % 13 == 6 and n(x * 2, y) > 0.4:
                v -= 0.15                                        # a hedge line across the hill
            cv.px(x, y, ramp.at(v, x, y), 0.4)
    for i, px_ in enumerate(range(30, W, 160)):                  # pylons and the sag of their wires
        base = near[px_] + 2
        top = base - 34
        for y in range(top, base):
            w = 1 + (y - top) // 7
            for x in (px_ - w, px_ + w):
                cv.px(x % W, y, ramp[0], 0.4)
            if (y - top) % 6 == 0:
                for x in range(px_ - w, px_ + w + 1):
                    cv.px(x % W, y, ramp[0], 0.4)
        for x in range(px_ - 6, px_ + 7):
            cv.px(x % W, top + 4, ramp[0], 0.4)
        nx = px_ + 160
        nb = near[nx % W] - 30
        for t in range(160):
            x = px_ + t
            y = int(top + 4 + (nb - top) * t / 160 + 7 * math.sin(math.pi * t / 160))
            if bayer(x, y) < 0.3:
                cv.px(x % W, y, ramp[0], 0.4)
    mx = 470                                                     # the mast
    for y in range(far[mx] - 40, far[mx]):
        cv.px(mx, y, ramp[1], 0.4)
    cv.px(mx, far[mx] - 41, P.RED[2], 0.9)
    save(cv, "country/" + name)


def far_camp():
    """The line's camp, miles off on the horizon: a glow over it, the floods
    as hard white points, the fence a faint line. Unshaded."""
    W, H = 320, 90
    cv = Canvas(W, H)
    rng = random.Random(151)
    cx, cy = 160, 74
    glow = Ramp((12, 14, 19), (17, 20, 26), (24, 27, 34), (33, 37, 44), (46, 50, 57), (64, 68, 74))
    for y in range(H):                                           # the glow dome, smooth
        for x in range(W):
            d = math.hypot((x - cx) / 2.4, (y - cy) * 1.25)
            k = clamp(1 - d / 72.0)
            if k <= 0:
                continue
            i = k * k * (len(glow) - 1) + bayer(x, y) * 0.9
            if i >= 0.5:
                cv.px(x, y, glow[min(len(glow) - 1, int(round(i)))], 0.5)
    for x in range(W):                                           # the ridge it's behind, in the far
        edge = clamp(min(x - 20, 300 - x) / 60.0)                 # hills' own colour, tapering off
        if edge <= 0:
            continue
        t = int(90 - edge * (14 - 5 * math.sin(x * 0.03) - 2 * math.sin(x * 0.11)))
        for y in range(t, H):
            cv.px(x, y, P.FAR_NIGHT.at(0.55 + (y - t) * 0.002, x, y), 0.4)
        if bayer(x, t) < 0.1:
            cv.px(x, t, P.MOON_RIM[0], 0.4)
    for x in range(100, 222):                                    # the fence line, picked out
        if bayer(x, 74) < 0.3:
            cv.px(x, 74, P.CHAINLINK[0], 0.5)
    for fx in (104, 122, 141, 160, 178, 197, 218):               # the floods
        fy = 66 + rng.randrange(-2, 3)
        cv.px(fx, fy - 4, P.FAR_NIGHT[2], 0.5)
        for y in range(fy - 3, 74):
            cv.px(fx, y, P.FAR_NIGHT[3], 0.5)
        cv.rect(fx - 1, fy - 5, 3, 1, P.FLOOD_WHITE[2], 0.9)
        cv.px(fx, fy - 6, P.FLOOD_WHITE[1], 0.9)
    save(cv, "country/far_camp")


def valley(name, dawn=False):
    """From the top of the hill: the valley, and in it the line's camp lit up
    like a ship. A perimeter fence, watchtowers, rows of tents and cabins,
    floodlight masts throwing pools on the mud, the floodlight truck parked
    inside, the road in. Hills beyond in silhouette. Unshaded. The sky above
    the ridge is left clear (the sky layer shows through). At dawn: greyer,
    no stars, the river pale with the sky, the floods still on."""
    R = P.FAR_DAWN if dawn else P.VALLEY_NIGHT
    RIM = P.DAWN_SKY[3] if dawn else P.MOON_RIM[0]
    W, H = 640, 220
    cv = Canvas(W, H)
    n = fbm(161, 640)
    rng = random.Random(162)
    far, near = _hills(163, W)
    for x in range(W):                                           # far hills, the valley floor
        ridge = far[x] - 30
        for y in range(ridge, H):
            cv.px(x, y, R.at(0.62 - (y - ridge) * 0.006, x, y), 0.4)
        if bayer(x, ridge) < 0.15:
            cv.px(x, ridge, RIM, 0.4)
        for y in range(110, H):
            v = 0.3 + (n(x * 4, y * 4) - 0.5) * 0.2 - (y - 110) * 0.002
            cv.px(x, y, R.at(v, x, y), 0.4)
    for k in range(7):                                           # hedge lines across the floor, closing up far off
        y0 = 112 + int(k * k * 2.2)
        for x in range(W):
            y = y0 + int(3 * math.sin(x * 0.013 + k * 2.1))
            if n(x * 5, k * 13) > 0.3:
                cv.px(x, y, R[0], 0.4)
    for x in range(40, 290):                                     # a river with the moon in it
        y = int(150 + 14 * math.sin(x * 0.018) + x * 0.05)
        if bayer(x, y) < 0.2:
            cv.px(x, y, RIM, 0.4)
    # The camp: a fence in perspective (near side lower, far side higher).
    x0, x1, yf, yn = 300, 560, 128, 168
    pools = [(330, 150), (390, 140), (450, 152), (510, 142), (540, 160), (360, 165)]
    lit = (Ramp(R[2], R[3], (62, 63, 64), (80, 80, 78), (100, 100, 96)) if dawn else
           Ramp(R[2], (22, 22, 22), (34, 33, 31), (50, 49, 46), (70, 70, 66)))
    for (px_, py_) in pools:                                     # light pools on the mud
        for y in range(py_ - 14, py_ + 14):
            for x in range(px_ - 40, px_ + 40):
                d = math.hypot((x - px_) / 40.0, (y - py_) / 14.0)
                if d < 1:
                    i = (1 - d) ** 1.5 * (len(lit) - 1) + bayer(x, y) * 0.9
                    cur = cv.get(x, y)
                    col = lit[max(0, min(len(lit) - 1, int(round(i))))]
                    if cur is None or sum(col) > sum(cur):
                        cv.px(x, y, col, 0.5)
    for row in range(4):                                         # tents and cabins, roofs catching the floods
        y = yf + 6 + row * 9
        for k in range(9 - row):
            x = x0 + 22 + k * 26 + row * 6
            w, h = 16, 5
            for yy in range(y, y + h):
                for xx in range(x, x + w):
                    lit = yy == y or (xx - x) < (y + h - yy)
                    cv.px(xx, yy, P.CANOPY.at(0.55 if lit else 0.15, xx, yy), 0.5)
            cv.rect(x, y + h, w, 1, VOID, 0.4)
    for (ax, ay, bx, by) in ((x0, yf, x1, yf), (x0 - 20, yn, x1 + 20, yn), (x0, yf, x0 - 20, yn),
                             (x1, yf, x1 + 20, yn)):
        steps = max(abs(bx - ax), abs(by - ay))
        for t in range(steps + 1):
            x = ax + (bx - ax) * t // max(1, steps)
            y = ay + (by - ay) * t // max(1, steps)
            cv.px(x, y, P.CHAINLINK[1], 0.5)
            if t % 10 == 0:
                cv.px(x, y - 1, P.CHAINLINK[0], 0.5)
                cv.px(x, y - 2, P.CHAINLINK[0], 0.5)
    for (tx, ty) in ((x0 - 20, yn), (x1 + 20, yn), (x0, yf), (x1, yf)):   # watchtowers
        for y in range(ty - 16, ty):
            cv.px(tx - 2, y, P.STEEL[1], 0.5)
            cv.px(tx + 2, y, P.STEEL[1], 0.5)
        cv.rect(tx - 4, ty - 20, 9, 4, P.STEEL[2], 0.5)
        cv.px(tx, ty - 19, P.FLOOD_WHITE[1], 0.9)
    for (px_, py_) in pools:                                     # the masts and their heads
        top = py_ - 34
        for y in range(top, py_):
            cv.px(px_, y, P.STEEL[2], 0.5)
        cv.rect(px_ - 2, top - 1, 5, 2, P.FLOOD_WHITE[2], 0.9)
        for t in range(1, 7):                                    # the haze right under the head
            for dx in range(-t, t + 1):
                if bayer(px_ + dx, top + t) < 0.05 - t * 0.05 - abs(dx) * 0.04 + 0.3:
                    cv.px(px_ + dx, top + t, mix(R[3], P.FLOOD_WHITE[0], 0.35 - t * 0.04), 0.5)
    # The floodlight truck, parked inside: a box, a cab, the mast folded.
    tx, ty = 470, 160
    cv.rect(tx, ty - 6, 18, 6, P.LINE_PAINT[3], 0.5)
    cv.rect(tx + 18, ty - 5, 6, 5, P.LINE_PAINT[2], 0.5)
    cv.rect(tx + 4, ty - 8, 10, 1, P.STEEL[3], 0.5)
    cv.px(tx + 2, ty, VOID, 0.4)
    cv.px(tx + 20, ty, VOID, 0.4)
    # The road in from the left, to the gate.
    for x in range(0, x0 - 20):
        y = int(196 - (x / (x0 - 20)) ** 1.2 * 28 + 4 * math.sin(x * 0.02))
        for t in range(3):
            cv.px(x, y + t, R[3] if t else P.CONCRETE[1], 0.4)
    # The near slope of your hill, dark across the bottom.
    for x in range(W):
        t = int(200 + 10 * math.sin(x * 0.01 + 1.0) + 4 * n(x * 3, 5))
        for y in range(t, H):
            cv.px(x, y, R[0], 0.4)
        if bayer(x, t) < 0.1:
            cv.px(x, t, RIM, 0.4)
    if not dawn:
        for _ in range(40):                                      # a few stars low over the hills
            x, y = rng.randrange(W), rng.randrange(0, 40)
            if cv.get(x, y) is None:
                cv.px(x, y, P.STAR[0], 0.5)
    save(cv, "country/" + name)


def build():
    bypass_ground()
    lane_ground()
    track_ground()
    yard_ground()
    field_ground()
    bank("bank", 201)
    bank("bank_path", 202, path=True)
    hedgerow("hedgerow", 211)
    hedgerow("hedgerow_gap", 212, gap=True)
    hedge_tree("hedge_tree_a", 221)
    hedge_tree("hedge_tree_b", 222, dead=True)
    gate()
    armco()
    overpass()
    road_sign()
    hill_crest()
    field_back()
    sky_night()
    sky_dawn()
    moon()
    far_layer("far_night", P.FAR_NIGHT, P.MOON_RIM[0])
    far_layer("far_dawn", P.FAR_DAWN, None)
    far_camp()
    valley("valley")
    valley("valley_dawn", dawn=True)
