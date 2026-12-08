"""The human body base. The player and every zombie (and, later, the Cordon, the
Free Roads, Jamie, Tash) are drawn by the SAME rig: a posed skeleton with
two-bone IK legs and arms, a shaded torso and a head. Only the LOOK changes:
skin, hair, clothes, tears, blood and posture.

Adapted from Night Shift's player.py (the posed skeleton + IK legs + 3-tone
limbs + selective dark outline); generalised to any outfit, both arms drawn
in the sprite (no torch arm), more animations and a 48x48 frame so a swing
or a fall fits.

Sheet layout: one ROW per animation, up to 8 frames each, 48x48 frames.
Feet on y = 46, body centred on x = 24, facing RIGHT (Godot flips for left).
Each sheet also writes <name>.json: {"frame": [48, 48], "columns": 8,
"anims": {name: {"row", "count", "fps", "loop"}}} so the game never hardcodes
frame numbers.
"""
import json
import math
import os
import random

from .core import Canvas, save, mix, ART
from . import palette as P

FW, FH = 48, 48
COLS = 8
FLOOR = 46


# ------------------------------------------------------------------ geometry
def ik(a, b, l1, l2, bend):
    """Two-bone IK from a to b. bend = +1: the joint bulges forward (+x),
    -1: backward. Returns the joint."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    d = max(0.01, min(l1 + l2 - 0.01, math.hypot(dx, dy)))
    ang = math.atan2(dy, dx)
    c = max(-1.0, min(1.0, (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d)))
    off = math.acos(c)
    j1 = (a[0] + math.cos(ang - off) * l1, a[1] + math.sin(ang - off) * l1)
    j2 = (a[0] + math.cos(ang + off) * l1, a[1] + math.sin(ang + off) * l1)
    return j1 if (j1[0] - j2[0]) * bend > 0 else j2


def limb(cv, a, b, width, cols, height=0.7):
    """A thick segment with a square brush. The side facing up / forward is lit
    (cols[2]), the other side shaded (cols[0])."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    ln = math.hypot(dx, dy) or 1.0
    nx, ny = dy / ln, -dx / ln               # normal: forward for a downward limb
    if nx < 0 or (nx == 0 and ny > 0):
        nx, ny = -nx, -ny
    steps = int(ln * 2) + 1
    half = (width - 1) / 2.0
    for i in range(steps + 1):
        t = i / steps
        px, py = a[0] + dx * t, a[1] + dy * t
        for ox in range(width):
            for oy in range(width):
                qx, qy = ox - half, oy - half
                o = qx * nx + qy * ny
                col = cols[1]
                if width >= 3 and o > half - 0.6:
                    col = cols[2]
                elif width >= 3 and o < -half + 0.6:
                    col = cols[0]
                elif width == 2 and o > 0:
                    col = cols[2]
                cv.px(int(round(px + qx)), int(round(py + qy)), col, height)


def lerp2(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


# ---------------------------------------------------------------- the look
class Look:
    """Everything about how a body is dressed. Colours are 3-4 tone lists."""

    def __init__(self, skin, hair, hair_style, top, top_style, legs, shoes,
                 torn=0.0, blood=0.0, seed=1, outline=P.OUTLINE):
        self.skin, self.hair, self.hair_style = skin, hair, hair_style
        self.top, self.top_style = top, top_style
        self.legs, self.shoes = legs, shoes
        self.torn, self.blood = torn, blood
        self.seed = seed
        self.outline = outline


PLAYER = Look(P.SKIN[0], P.HAIR["player"], "ponytail", P.HOODIE, "hoodie", P.JEANS, P.TRAINERS)
ZOMBIE_A = Look(P.ZOMBIE_SKIN[0], P.HAIR["zombie"], "messy", P.SHIRT_TORN, "shirt",
                P.TROUSERS_TORN, P.SHOE_OLD, torn=0.35, blood=0.6, seed=7)


# ------------------------------------------------------------------ drawing
def _shoe(cv, foot, cols, flat=True):
    x, y = int(round(foot[0])), int(round(foot[1]))
    cv.rect(x - 2, y - 2, 6, 2, cols[0], 0.6)
    cv.rect(x - 2, y - 2, 5, 1, cols[1], 0.65)
    cv.rect(x - 2, y, 6, 1, cols[2] if flat else cols[1], 0.35)    # the pale sole
    cv.px(x + 3, y - 1, cols[1], 0.7)


def _torso(cv, look, top, hip, lean, ox, oy, rng):
    """Shoulders to hips. lean: x offset of the shoulders over the hip."""
    T = look.top
    hy, ty = int(round(hip[1])), int(round(top))
    hx = hip[0]
    for y in range(ty, hy + 1):
        k = (y - ty) / max(1, hy - ty)
        cx = hx + lean * (1 - k)
        w = 10 if k < 0.35 else 9
        x0 = int(round(cx - w / 2.0))
        for x in range(x0, x0 + w):
            col = T[2]
            if x <= x0 + 1:
                col = T[1]                                   # the far side in shade
            if x >= x0 + w - 2:
                col = T[3]                                   # the near side lit
            if look.top_style == "hoodie":
                if y >= hy - 1:
                    col = T[1]                               # ribbed hem
                elif k > 0.55 and x0 + 3 <= x <= x0 + w - 2:
                    col = T[1] if x == x0 + 3 or y == int(ty + (hy - ty) * 0.55) + 1 else col   # pocket seam
            elif look.top_style == "shirt":
                if x == x0 + w - 3 and y % 3 == 0:
                    col = T[0]                               # buttons
                if y >= hy - 1:
                    col = look.legs[0]                       # belt line
            if look.torn > 0 and rng.random() < look.torn * 0.12 and 0 < x - x0 < w - 1:
                col = look.skin[0]                           # a hole showing skin
            cv.px(x + ox, y + oy, col, 0.82)
    sx = int(round(hx + lean - 5))
    if look.top_style == "hoodie":
        cv.rect(sx + ox - 1, ty + oy - 1, 4, 3, T[1], 0.9)    # the hood, bunched at the back
        cv.px(sx + ox + 7, ty + oy + 2, T[3], 0.95)           # drawstrings
        cv.px(sx + ox + 7, ty + oy + 4, T[3], 0.95)
    elif look.top_style == "shirt":
        cv.rect(sx + ox + 4, ty + oy, 4, 1, T[3], 0.9)         # collar
    if look.torn > 0:
        # Ragged hem: bites out of the bottom edge.
        for x in range(sx, sx + 10):
            X, Y = x + ox, hy + oy
            if 0 <= X < cv.w and 0 <= Y < cv.h and rng.random() < look.torn:
                cv.c[Y][X] = None
    if look.blood > 0:
        # Down the front of the shirt, from the mouth.
        for y in range(ty, ty + int((hy - ty) * look.blood)):
            for x in range(sx + 6, sx + 9):
                if rng.random() < 0.55 - (y - ty) * 0.03:
                    cv.px(x + ox, y + oy, P.RED[rng.choice((0, 0, 1))], 0.8)


def _head(cv, look, top, cx, ox, oy, tilt=0, mouth_open=False, hair_swing=0):
    """A head facing right: skin block, jaw shadow, eye, brow, nose, ear, hair."""
    S, H = look.skin, look.hair
    x0, y0 = int(round(cx - 3)) + ox, int(round(top)) + oy
    cv.rect(x0, y0 + 2, 7, 8, S[1], 0.85)
    cv.rect(x0, y0 + 2, 2, 7, S[0], 0.7)                  # back of the head in shade
    cv.rect(x0 + 5, y0 + 3, 2, 5, S[2], 0.9)              # the lit face
    cv.rect(x0 + 1, y0 + 9, 5, 1, S[0], 0.6)              # jaw
    cv.px(x0 + 2, y0 + 6, S[0], 0.6)                      # ear
    zombie = look.hair_style == "messy" and look.blood > 0
    eye = (150, 146, 128) if zombie else (14, 12, 12)     # milky, or dark
    cv.px(x0 + 5, y0 + 5 + tilt, eye, 0.5)
    cv.px(x0 + 5, y0 + 4 + tilt, H[1], 0.7)              # brow
    cv.px(x0 + 7, y0 + 6 + tilt, S[1], 0.9)              # nose
    if mouth_open:
        cv.rect(x0 + 5, y0 + 8, 2, 2, (20, 8, 8), 0.3)
    else:
        cv.px(x0 + 5, y0 + 8, S[0], 0.6)
    if look.blood > 0:
        cv.px(x0 + 6, y0 + 9, P.RED[1], 0.7)              # chin
        cv.px(x0 + 5, y0 + 10, P.RED[0], 0.7)
    cv.rect(x0 + 2, y0 + 10, 3, 1, S[0], 0.6)              # neck
    # Hair.
    if look.hair_style == "ponytail":
        cv.rect(x0 - 1, y0, 8, 3, H[1], 0.9)
        cv.rect(x0 - 1, y0 + 3, 2, 3, H[1], 0.9)
        cv.rect(x0, y0, 5, 1, H[2], 0.95)
        cv.px(x0 + 6, y0 + 3, H[0], 0.9)
        tx = x0 - 2 - (1 if hair_swing > 0 else 0)
        cv.rect(tx, y0 + 2, 2, 2, H[1], 0.85)             # the tie
        for i in range(4):                                # the tail, swinging
            cv.px(tx - (i // 2) - (hair_swing if i > 1 else 0), y0 + 4 + i, H[0] if i == 3 else H[1], 0.8)
    elif look.hair_style == "messy":
        cv.rect(x0 - 1, y0, 8, 3, H[1], 0.9)
        cv.rect(x0 - 1, y0 + 3, 2, 4, H[1], 0.9)
        for dx in (0, 2, 5):
            cv.px(x0 + dx, y0 - 1, H[2], 0.95)            # clumps sticking up
        cv.px(x0 + 3, y0 + 1, look.skin[0], 0.6)          # a bald patch, torn scalp
        cv.px(x0 + 4, y0 + 1, P.RED[0], 0.6)
    else:  # short
        cv.rect(x0 - 1, y0, 8, 3, H[1], 0.9)
        cv.rect(x0 - 1, y0 + 3, 2, 3, H[1], 0.9)
        cv.rect(x0, y0, 5, 1, H[2], 0.95)


def _item(cv, kind, hand, angle, ox, oy):
    """Something held: a pipe (angle = where it points), a bottle, a brick."""
    hx, hy = hand[0] + ox, hand[1] + oy
    if kind == "pipe":
        dx, dy = math.cos(angle), math.sin(angle)
        for i in range(-3, 15):
            col = P.PIPE[2] if i in (10, 11) else (P.PIPE[1] if i % 5 else P.PIPE[0])
            cv.px(int(round(hx + dx * i)), int(round(hy + dy * i)), col, 0.9)
            cv.px(int(round(hx + dx * i - dy)), int(round(hy + dy * i + dx)), P.PIPE[0], 0.7)
    elif kind == "bottle":
        cv.rect(int(hx) - 1, int(hy) - 4, 2, 5, (34, 52, 40), 0.8)
        cv.px(int(hx) - 1, int(hy) - 5, (60, 74, 62), 0.9)
    elif kind == "brick":
        cv.rect(int(hx) - 2, int(hy) - 3, 5, 3, P.BRICK[2], 0.85)
        cv.px(int(hx) + 2, int(hy) - 3, P.BRICK[4], 0.9)


def draw_pose(cv, look, ox, oy, p, rng):
    """One frame. p: dict of joints in frame coords (see the pose builders)."""
    hip = p["hip"]
    lean = p.get("lean", 0.0)
    top = p["top"]
    shoulder_f = (hip[0] + lean + 1.5, top + 2)
    shoulder_b = (hip[0] + lean - 1.5, top + 2)
    dark_legs = [mix(c, (0, 0, 0), 0.32) for c in look.legs]
    dark_shoes = [mix(c, (0, 0, 0), 0.32) for c in look.shoes]
    dark_top = [mix(c, (0, 0, 0), 0.3) for c in look.top[:3]]
    dark_skin = [mix(c, (0, 0, 0), 0.25) for c in look.skin]

    def O(q):
        return (q[0] + ox, q[1] + oy)

    # Back arm, back leg (darker, behind the body).
    if p.get("back_hand"):
        hb = p["back_hand"]
        eb = ik(shoulder_b, hb, 6.0, 6.0, p.get("back_elbow", -1))
        limb(cv, O(shoulder_b), O(eb), 3, dark_top)
        limb(cv, O(eb), O(hb), 2, dark_skin)
        if p.get("item_hand") == "back":
            _item(cv, p["item"], hb, p.get("item_angle", 0.0), ox, oy)
    bf = p["back_foot"]
    k = ik(hip, bf, 9.0, 9.0, p.get("back_knee", 1))
    limb(cv, O(hip), O(k), 4, dark_legs)
    limb(cv, O(k), O(bf), 4, dark_legs)
    if p.get("torn_leg") == "back":
        limb(cv, O(lerp2(k, bf, 0.55)), O(bf), 3, dark_skin)
    _shoe(cv, O(bf), dark_shoes)
    # Torso, front leg, head.
    _torso(cv, look, top, hip, lean, ox, oy, rng)
    ff = p["front_foot"]
    k = ik(hip, ff, 9.0, 9.0, p.get("front_knee", 1))
    limb(cv, O(hip), O(k), 4, look.legs)
    limb(cv, O(k), O(ff), 4, look.legs)
    if p.get("torn_leg") == "front":
        limb(cv, O(lerp2(k, ff, 0.55)), O(ff), 3, look.skin)
    _shoe(cv, O(ff), look.shoes)
    head_cx = hip[0] + lean + 1 + p.get("head_fwd", 0.0)
    _head(cv, look, p.get("head_top", top - 12), head_cx, ox, oy, p.get("tilt", 0),
          p.get("mouth", False), p.get("hair_swing", 0))
    # Front arm last: over the body.
    if p.get("front_hand"):
        hf = p["front_hand"]
        ef = ik(shoulder_f, hf, 6.0, 6.0, p.get("front_elbow", -1))
        limb(cv, O(shoulder_f), O(ef), 3, look.top[1:4])
        limb(cv, O(ef), O(hf), 2, look.skin)
        cv.rect(int(round(hf[0])) + ox - 1, int(round(hf[1])) + oy - 1, 2, 2, look.skin[1], 0.8)
        if p.get("item_hand") == "front":
            _item(cv, p["item"], hf, p.get("item_angle", 0.0), ox, oy)


def _outline(cv, look, ox, oy):
    """Dark 1 px outline outside the silhouette, inside this frame only, so
    figures read against lit windows and streetlights."""
    add = []
    for y in range(oy, oy + FH):
        for x in range(ox, ox + FW):
            if cv.c[y][x] is None:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if ox <= nx < ox + FW and oy <= ny < oy + FH and cv.c[ny][nx] is not None \
                            and cv.c[ny][nx] != look.outline:
                        add.append((x, y))
                        break
    for x, y in add:
        cv.px(x, y, look.outline, 0.2)


# -------------------------------------------------------------------- poses
def stand(bob=0, **kw):
    """A neutral standing pose; keyword overrides."""
    p = dict(hip=(24, 29 + bob), top=17 + bob, head_top=5 + bob, lean=0.0,
             back_foot=(21, FLOOR), front_foot=(27, FLOOR),
             back_hand=(22, 30 + bob), front_hand=(26, 30 + bob))
    p.update(kw)
    return p


def crouched(**kw):
    p = dict(hip=(23, 38), top=27, head_top=16, lean=3.0,
             back_foot=(19, FLOOR), front_foot=(30, FLOOR), front_knee=1, back_knee=1,
             back_hand=(25, 37), front_hand=(30, 37))
    p.update(kw)
    return p


def player_anims():
    """You (17, never named). Every animation the player uses."""
    A = {}
    A["idle"] = ([stand(b, hair_swing=0) for b in (0, 0, 1, 1)], 3, True)
    walk = []
    for i, (bf, ff, bob, arm) in enumerate([
            ((18, FLOOR), (29, FLOOR), 0, 2.5), ((20, FLOOR), (27, FLOOR), 1, 1.0),
            ((24, FLOOR - 3), (23, FLOOR), -1, -1.0), ((29, FLOOR), (18, FLOOR), 0, -2.5),
            ((27, FLOOR), (20, FLOOR), 1, -1.0), ((23, FLOOR), (24, FLOOR - 3), -1, 1.0)]):
        walk.append(stand(bob, back_foot=bf, front_foot=ff,
                          back_hand=(22 - arm, 30 + bob), front_hand=(26 + arm, 30 + bob),
                          hair_swing=1 if i % 3 == 2 else 0))
    A["walk"] = (walk, 9, True)
    run = []
    for i, (bf, ff, bob, arm) in enumerate([
            ((14, FLOOR - 1), (32, FLOOR), 1, 4), ((18, FLOOR - 5), (28, FLOOR), 0, 2),
            ((24, FLOOR - 7), (25, FLOOR - 2), -2, -1), ((32, FLOOR), (14, FLOOR - 1), 1, -4),
            ((28, FLOOR), (18, FLOOR - 5), 0, -2), ((25, FLOOR - 2), (24, FLOOR - 7), -2, 1)]):
        run.append(stand(bob, lean=3.0, head_fwd=1.0, back_foot=bf, front_foot=ff,
                         back_hand=(24 - arm * 1.6, 27 + bob + abs(arm) * 0.4),
                         front_hand=(29 + arm * 1.6, 27 + bob - arm * 0.6),
                         hair_swing=1))
    A["run"] = (run, 12, True)
    A["crouch"] = ([crouched(), crouched(head_top=17, top=28)], 1.5, True)
    cw = []
    for bf, ff in (((17, FLOOR), (31, FLOOR)), ((20, FLOOR - 2), (30, FLOOR)),
                   ((22, FLOOR), (28, FLOOR)), ((18, FLOOR), (31, FLOOR - 2))):
        cw.append(crouched(back_foot=bf, front_foot=ff))
    A["crouch_walk"] = (cw, 7, True)
    # Huddled down behind low cover (a sofa, bins): knees hugged, head down,
    # about 23 px tall against the crouch's 31.
    A["huddle"] = ([crouched(hip=(23, 41), top=32, head_top=23, lean=5.0, back_foot=(20, FLOOR),
                             front_foot=(28, FLOOR), back_hand=(28, 39), front_hand=(29, 40)),
                    crouched(hip=(23, 41), top=33, head_top=24, lean=5.0, back_foot=(20, FLOOR),
                             front_foot=(28, FLOOR), back_hand=(28, 40), front_hand=(29, 41))], 1.2, True)
    # Climbing a ladder, side on: hands up on the rungs, knees high, alternating.
    climb = []
    for i in range(4):
        up = i % 2 == 0
        climb.append(stand(0, hip=(22, 28), top=16, head_top=4, lean=1.0,
                           back_foot=(25, FLOOR - (8 if up else 0)), front_foot=(26, FLOOR - (0 if up else 8)),
                           back_knee=1, front_knee=1,
                           back_hand=(28, 8 if up else 14), front_hand=(28, 14 if up else 8),
                           back_elbow=-1, front_elbow=-1))
    A["climb"] = (climb, 6, True)
    # Over a fence / onto a ledge: reach, pull, swing the legs, land.
    A["mantle"] = ([
        stand(0, lean=2.0, back_hand=(29, 10), front_hand=(31, 11), back_foot=(20, FLOOR), front_foot=(26, FLOOR - 4)),
        dict(hip=(26, 30), top=20, head_top=8, lean=4.0, back_foot=(20, 40), front_foot=(27, 38),
             back_hand=(31, 30), front_hand=(33, 30)),
        dict(hip=(26, 32), top=22, head_top=11, lean=6.0, back_foot=(34, 36), front_foot=(37, 38),
             front_knee=-1, back_knee=-1, back_hand=(30, 34), front_hand=(32, 34)),
        crouched(),
    ], 8, False)
    # The pipe: up and back, further, the strike, follow through, recover.
    PI = math.pi
    A["swing"] = ([
        stand(0, lean=-1.0, back_hand=(20, 20), front_hand=(22, 19), item="pipe", item_hand="front", item_angle=-PI * 0.62),
        stand(0, lean=-2.0, back_hand=(19, 17), front_hand=(21, 15), item="pipe", item_hand="front", item_angle=-PI * 0.8,
              back_foot=(19, FLOOR), front_foot=(28, FLOOR)),
        stand(1, lean=4.0, head_fwd=1.0, back_hand=(30, 24), front_hand=(33, 23), item="pipe", item_hand="front",
              item_angle=-0.05, back_foot=(17, FLOOR), front_foot=(31, FLOOR)),
        stand(1, lean=3.0, back_hand=(29, 30), front_hand=(31, 30), item="pipe", item_hand="front", item_angle=0.7,
              back_foot=(17, FLOOR), front_foot=(31, FLOOR)),
        stand(0, back_hand=(23, 29), front_hand=(27, 29), item="pipe", item_hand="front", item_angle=1.35),
    ], 14, False)
    A["throw"] = ([
        stand(0, lean=-1.5, back_hand=(15, 18), front_hand=(29, 24), item="bottle", item_hand="back",
              back_foot=(19, FLOOR), front_foot=(29, FLOOR)),
        stand(0, lean=3.0, back_hand=(32, 16), front_hand=(25, 30), back_foot=(18, FLOOR), front_foot=(30, FLOOR)),
        stand(1, lean=3.5, back_hand=(32, 28), front_hand=(24, 31), back_foot=(18, FLOOR), front_foot=(30, FLOOR)),
    ], 12, False)
    A["hurt"] = ([
        stand(0, lean=-3.0, head_fwd=-1.0, back_hand=(18, 24), front_hand=(21, 23), front_foot=(29, FLOOR)),
        stand(1, lean=-2.0, back_hand=(20, 28), front_hand=(23, 27)),
    ], 8, False)
    # Turning: on the knees, hunched, then down.
    A["dead"] = ([
        dict(hip=(23, 36), top=24, head_top=13, lean=2.0, back_foot=(16, FLOOR), front_foot=(30, FLOOR),
             back_hand=(24, 34), front_hand=(28, 36)),
        dict(hip=(22, 38), top=28, head_top=19, lean=6.0, head_fwd=2.0, back_foot=(14, FLOOR), front_foot=(28, FLOOR),
             back_hand=(30, 42), front_hand=(33, 44), tilt=1),
        dict(hip=(16, 42), top=38, head_top=34, lean=14.0, head_fwd=4.0, back_foot=(5, FLOOR), front_foot=(9, FLOOR - 1),
             back_knee=-1, front_knee=-1, back_hand=(36, 45), front_hand=(38, 45), tilt=1),
    ], 5, False)
    return A


def zombie_anims():
    """A zombie: same rig, hunched, head hanging forward, arms wrong."""
    A = {}
    idle = []
    for i, sway in enumerate((0.0, 1.0, 2.0, 1.0)):
        idle.append(stand(1, lean=2.0 + sway, head_fwd=1.5 + sway * 0.5, head_top=7, top=18,
                          back_hand=(21 + sway, 33), front_hand=(27 + sway, 35),
                          tilt=1 if i == 2 else 0, torn_leg="front"))
    A["idle"] = (idle, 2.2, True)
    # The shamble: the right leg steps, the left one drags behind.
    sh = []
    for i in range(8):
        t = i / 8.0
        step = math.sin(t * math.tau)
        bf = (19 - 2 * math.cos(t * math.tau), FLOOR)                  # the dragged foot slides
        ff = (26 + 4 * step, FLOOR - max(0, 3 * math.sin(t * math.tau + 0.8)))
        bob = 1 if step > 0.3 else 0
        sh.append(stand(bob + 1, lean=3.0 + step * 0.8, head_fwd=2.0, head_top=7 + bob, top=18 + bob,
                        back_foot=bf, front_foot=ff, back_knee=1,
                        back_hand=(22, 34 + bob), front_hand=(29 + step, 33 + bob),
                        mouth=(i in (3, 4)), torn_leg="front"))
    A["shamble"] = (sh, 6, True)
    # The lurch (chasing): faster, both arms out, head forward.
    lu = []
    for i, (bf, ff, bob) in enumerate([((17, FLOOR), (31, FLOOR), 0), ((20, FLOOR - 4), (28, FLOOR), -1),
                                       ((24, FLOOR - 2), (24, FLOOR), 1), ((31, FLOOR), (17, FLOOR), 0),
                                       ((28, FLOOR), (20, FLOOR - 4), -1), ((24, FLOOR), (24, FLOOR - 2), 1)]):
        lu.append(stand(bob + 1, lean=5.0, head_fwd=3.0, head_top=8 + bob, top=19 + bob,
                        back_foot=bf, front_foot=ff, back_hand=(36, 22 + bob + (i % 2)),
                        front_hand=(38, 24 + bob - (i % 2)), back_elbow=1, front_elbow=1,
                        mouth=True, torn_leg="front"))
    A["lurch"] = (lu, 10, True)
    A["attack"] = ([
        stand(1, lean=-1.0, head_top=6, back_hand=(27, 10), front_hand=(30, 11), mouth=True, torn_leg="front"),
        stand(2, lean=8.0, head_fwd=4.0, head_top=11, top=21, back_hand=(40, 22), front_hand=(42, 24),
              back_foot=(15, FLOOR), front_foot=(33, FLOOR), back_elbow=1, front_elbow=1, mouth=True, torn_leg="front"),
        stand(2, lean=7.0, head_fwd=4.0, head_top=12, top=21, back_hand=(36, 31), front_hand=(38, 32),
              back_foot=(15, FLOOR), front_foot=(33, FLOOR), mouth=True, torn_leg="front"),
        stand(1, lean=3.0, head_fwd=2.0, head_top=7, back_hand=(25, 33), front_hand=(30, 33), torn_leg="front"),
    ], 9, False)
    A["stagger"] = ([
        stand(1, lean=-4.0, head_fwd=-2.0, head_top=6, back_hand=(16, 26), front_hand=(19, 25), torn_leg="front"),
        stand(1, lean=-2.0, head_fwd=-1.0, head_top=7, back_hand=(19, 31), front_hand=(22, 31), torn_leg="front"),
    ], 6, False)
    A["dead"] = ([
        stand(1, lean=-5.0, head_fwd=-2.0, back_hand=(15, 24), front_hand=(18, 22), torn_leg="front"),
        dict(hip=(20, 38), top=29, head_top=19, lean=-6.0, back_foot=(26, FLOOR), front_foot=(31, FLOOR),
             back_hand=(10, 34), front_hand=(12, 33), torn_leg="front"),
        dict(hip=(26, 43), top=41, head_top=37, lean=-17.0, head_fwd=-5.0, back_foot=(39, FLOOR), front_foot=(43, FLOOR - 1),
             back_knee=-1, front_knee=-1, back_hand=(4, 45), front_hand=(6, 44), torn_leg="front"),
    ], 7, False)
    return A


# --------------------------------------------------------------------- sheet
def build_sheet(name, look, anims):
    rows = len(anims)
    cv = Canvas(FW * COLS, FH * rows)
    meta = {"frame": [FW, FH], "columns": COLS, "anims": {}}
    for r, (anim, (frames, fps, loop)) in enumerate(anims.items()):
        assert len(frames) <= COLS, anim
        meta["anims"][anim] = {"row": r, "count": len(frames), "fps": fps, "loop": loop}
        for i, pose in enumerate(frames):
            rng = random.Random(look.seed * 1000 + r * 31 + i)
            # Each frame on its own canvas, then copied in: nothing a pose
            # draws past its cell (a foot's outline) can bleed into the next.
            fc = Canvas(FW, FH)
            draw_pose(fc, look, 0, 0, pose, rng)
            _outline(fc, look, 0, 0)
            ox, oy = i * FW, r * FH
            for y in range(FH):
                for x in range(FW):
                    if fc.c[y][x] is not None:
                        cv.px(ox + x, oy + y, fc.c[y][x], fc.hg[y][x])
    save(cv, "characters/" + name)
    with open(os.path.join(ART, "characters", name + ".json"), "w") as f:
        json.dump(meta, f, indent=1)


def build():
    build_sheet("player", PLAYER, player_anims())
    build_sheet("zombie_a", ZOMBIE_A, zombie_anims())
