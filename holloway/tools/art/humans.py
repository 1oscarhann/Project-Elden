"""The human body base. The player, Jamie, every zombie, the line's soldiers
and Marsh (and, later, the crossroads, Tash) are drawn by the SAME rig: a posed skeleton with
two-bone IK legs and arms, a shaded torso and a head. Only the LOOK changes:
skin, hair, clothes, tears, blood and posture.

Adapted from Night Shift's player.py (the posed skeleton + IK legs + 3-tone
limbs + selective dark outline); generalised to any outfit, both arms drawn
in the sprite (no torch arm), more animations and a 48x48 frame so a swing
or a fall fits.

Sheet layout: one ROW per animation, up to 8 frames each, 48x48 frames.
Feet on y = 46, body centred on x = 24, facing RIGHT (Godot flips for left).
A Look with size < 1 (Jamie) scales every pose about the feet: limbs and
torso shrink, the head stays nearly full size, so he reads as a child.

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
                 torn=0.0, blood=0.0, seed=1, outline=P.OUTLINE, size=1.0,
                 hat=None, hands=None, long_sleeves=False, armband=False, boots=False, lined=False):
        self.size = size
        # The line's kit: hat = the helmet / cap ramp, hands = gloves (None:
        # skin), long sleeves to the wrist, the red armband on the near arm,
        # boots, and lines on an older face.
        self.hat, self.hands = hat, hands
        self.long_sleeves, self.armband, self.boots, self.lined = long_sleeves, armband, boots, lined
        self.skin, self.hair, self.hair_style = skin, hair, hair_style
        self.top, self.top_style = top, top_style
        self.legs, self.shoes = legs, shoes
        self.torn, self.blood = torn, blood
        self.seed = seed
        self.outline = outline


PLAYER = Look(P.SKIN[0], P.HAIR["player"], "ponytail", P.HOODIE, "hoodie", P.JEANS, P.TRAINERS)
# Jamie: your brother, so the same skin and hair. A mustard hoodie far too big
# for him (big_hoodie: long hem, sleeves over his hands). "jamie_hood" is the
# same boy with the hood up, for outside.
JAMIE = Look(P.SKIN[0], P.HAIR["player"], "kid", P.JAMIE_HOODIE, "big_hoodie", P.JOGGERS,
             P.KID_TRAINERS, seed=9, size=0.72)
JAMIE_HOOD = Look(P.SKIN[0], P.HAIR["player"], "hood", P.JAMIE_HOODIE, "big_hoodie", P.JOGGERS,
                  P.KID_TRAINERS, seed=9, size=0.72)
ZOMBIE_A = Look(P.ZOMBIE_SKIN[0], P.HAIR["zombie"], "messy", P.SHIRT_TORN, "shirt",
                P.TROUSERS_TORN, P.SHOE_OLD, torn=0.35, blood=0.6, seed=7)
# Chapter two's dead, out of town: a road worker (hi-vis, long sleeves, the
# tape across the chest), a farmer (wax jacket, wellies, grey hair), and one
# of the line's own (fatigues and the red armband, the helmet gone). The same
# rig and anims as zombie_a.
ZOMBIE_HIVIS = Look(P.ZOMBIE_SKIN[1], P.HAIR["zombie"], "messy", P.HIVIS, "hivis",
                    P.TROUSERS_TORN, P.BOOTS, torn=0.25, blood=0.45, seed=41, long_sleeves=True, boots=True)
ZOMBIE_FARM = Look(P.ZOMBIE_SKIN[0], P.HAIR["grey"], "messy", P.WAX, "jacket",
                   P.FATIGUE_LEGS, P.WELLIES, torn=0.2, blood=0.5, seed=43, long_sleeves=True, boots=True)
ZOMBIE_LINE = Look(P.ZOMBIE_SKIN[1], P.HAIR["zombie"], "messy", P.FATIGUE_TOP, "fatigues",
                   P.FATIGUE_LEGS, P.BOOTS, torn=0.3, blood=0.7, seed=45, long_sleeves=True,
                   armband=True, boots=True)
# One of the crossroads, dead on the bypass by the van they looted (ch2 sets
# up ch4): a dark work coat, the hood up, jeans, boots. Only idle and dead.
RAIDER_A = Look(P.SKIN[2], P.HAIR["dark"], "hood", P.RAIDER_COAT, "jacket", P.JEANS, P.BOOTS,
                torn=0.1, blood=0.7, seed=51, long_sleeves=True, boots=True)
# The line. Soldiers: fatigues, a helmet, webbing, boots, a red armband (the
# only colour on them). Two faces so a checkpoint isn't clones.
SOLDIER_A = Look(P.SKIN[1], P.HAIR["dark"], "helmet", P.FATIGUE_TOP, "fatigues", P.FATIGUE_LEGS,
                 P.BOOTS, seed=21, hat=P.HELMET, long_sleeves=True, armband=True, boots=True)
SOLDIER_B = Look(P.SKIN[2], P.HAIR["dark"], "helmet", P.FATIGUE_TOP, "fatigues", P.FATIGUE_LEGS,
                 P.BOOTS, seed=22, hat=P.HELMET, long_sleeves=True, armband=True, boots=True)
# Commander Marsh: a long dark greatcoat to the knees, black gloves, a peaked
# cap with a red band, grey at the temples. Tall and straight. His silhouette
# (cap peak + coat skirt) reads at a glance against the floodlights.
MARSH = Look(P.MARSH_SKIN, P.HAIR["grey"], "cap", P.MARSH_COAT, "coat", P.MARSH_TROUSERS, P.BOOTS,
             seed=31, hat=P.CAP, hands=P.GLOVES, long_sleeves=True, boots=True, lined=True, size=1.05)


# ------------------------------------------------------------------ drawing
def _shoe(cv, foot, cols, flat=True, small=False, boots=False):
    x, y = int(round(foot[0])), int(round(foot[1]))
    if boots:
        cv.rect(x - 2, y - 4, 4, 2, cols[1], 0.62)        # the boot's upper, over the ankle
        cv.px(x + 1, y - 4, cols[2], 0.7)
    if small:
        cv.rect(x - 1, y - 1, 4, 1, cols[1], 0.65)
        cv.rect(x - 1, y, 4, 1, cols[2], 0.35)
        cv.px(x + 2, y - 1, cols[2], 0.7)                  # a scuffed white toe
        return
    cv.rect(x - 2, y - 2, 6, 2, cols[0], 0.6)
    cv.rect(x - 2, y - 2, 5, 1, cols[1], 0.65)
    cv.rect(x - 2, y, 6, 1, cols[2] if flat else cols[1], 0.35)    # the pale sole
    cv.px(x + 3, y - 1, cols[1], 0.7)


def _torso(cv, look, top, hip, lean, ox, oy, rng):
    """Shoulders to hips. lean: x offset of the shoulders over the hip."""
    T = look.top
    big = look.top_style == "big_hoodie"
    coat = look.top_style == "coat"
    hy, ty = int(round(hip[1])), int(round(top))
    hx = hip[0]
    # An oversized hoodie hangs past the hips and flares a little at the hem.
    # A greatcoat hangs to the knees and flares more.
    hem = hy + (2 if big else (9 if coat else 0))
    for y in range(ty, hem + 1):
        k = min(1.0, (y - ty) / max(1, hy - ty))
        cx = hx + lean * (1 - k)
        if coat:
            w = 10 if y <= hy else 10 + min(3, (y - hy) // 3)
        else:
            w = (9 if y < hem - 1 else 10) if big else (10 if k < 0.35 else 9)
        x0 = int(round(cx - w / 2.0))
        for x in range(x0, x0 + w):
            col = T[2]
            if x <= x0 + 1:
                col = T[1]                                   # the far side in shade
            if x >= x0 + w - 2:
                col = T[3]                                   # the near side lit
            if big:
                if y >= hem - 1:
                    col = T[1]                               # the hem, hanging low
                elif y == int(ty + (hy - ty) * 0.6) and x0 + 2 <= x <= x0 + w - 2:
                    col = T[1]                               # the big front pocket
            elif look.top_style == "hoodie":
                if y >= hy - 1:
                    col = T[1]                               # ribbed hem
                elif k > 0.55 and x0 + 3 <= x <= x0 + w - 2:
                    col = T[1] if x == x0 + 3 or y == int(ty + (hy - ty) * 0.55) + 1 else col   # pocket seam
            elif look.top_style == "shirt":
                if x == x0 + w - 3 and y % 3 == 0:
                    col = T[0]                               # buttons
                if y >= hy - 1:
                    col = look.legs[0]                       # belt line
            elif look.top_style == "fatigues":
                if ty + 2 <= y <= ty + 4 and x0 + w - 5 <= x <= x0 + w - 3:
                    col = T[3] if y == ty + 2 else T[1]      # a chest pocket, the flap catching light
                if y >= hy - 1:
                    col = T[0]                               # webbing belt
                    if x == x0 + w - 3:
                        col = T[3]                           # the buckle
                elif hy - 4 <= y < hy - 1 and x0 + w - 4 <= x <= x0 + w - 3:
                    col = T[1]                               # a pouch on the belt
            elif look.top_style == "hivis":
                if y in (ty + int((hy - ty) * 0.42), ty + int((hy - ty) * 0.72)) and x0 + 1 <= x <= x0 + w - 2:
                    col = P.HIVIS_TAPE                       # reflective tape, catching any light
                elif x == x0 + w - 3:
                    col = T[1]                               # the zip
                if y >= hy - 1:
                    col = T[1]
            elif look.top_style == "jacket":
                if x == x0 + w - 3:
                    col = T[1]                               # the zip
                if k > 0.6 and y == int(ty + (hy - ty) * 0.66) and x0 + 2 <= x <= x0 + w - 4:
                    col = T[0]                               # pocket flaps
                if y >= hy - 1:
                    col = T[1]
            elif coat:
                if x >= x0 + w - 2 and y > ty + 1:
                    col = T[3] if y <= hy - 2 else T[2]      # the front edge, the light on it
                if y <= hy - 3 and x in (x0 + w - 4, x0 + w - 2) and (y - ty) % 3 == 2:
                    col = T[0]                               # double-breasted: two rows of buttons
                if y in (hy - 2, hy - 1):
                    col = T[0] if x != x0 + w - 3 else T[3]  # the belt, a buckle
                if y > hy and x == x0 + w - 3:
                    col = T[0]                               # where the skirt opens
                if y == hem:
                    col = T[0]                               # the hem, in shadow
            if look.torn > 0 and rng.random() < look.torn * 0.12 and 0 < x - x0 < w - 1:
                col = look.skin[0]                           # a hole showing skin
            cv.px(x + ox, y + oy, col, 0.82)
    sx = int(round(hx + lean - 5))
    if big and look.hair_style != "hood":
        cv.rect(sx + ox - 1, ty + oy - 2, 4, 4, T[1], 0.9)    # the hood down, a big lump at the back
        cv.rect(sx + ox, ty + oy - 2, 2, 1, T[2], 0.95)
        cv.px(sx + ox + 7, ty + oy + 2, T[3], 0.95)           # drawstrings, chewed
        cv.px(sx + ox + 7, ty + oy + 3, T[3], 0.95)
    elif big:
        cv.px(sx + ox + 7, ty + oy + 1, T[3], 0.95)
    elif look.top_style == "hoodie":
        cv.rect(sx + ox - 1, ty + oy - 1, 4, 3, T[1], 0.9)    # the hood, bunched at the back
        cv.px(sx + ox + 7, ty + oy + 2, T[3], 0.95)           # drawstrings
        cv.px(sx + ox + 7, ty + oy + 4, T[3], 0.95)
    elif look.top_style == "shirt":
        cv.rect(sx + ox + 4, ty + oy, 4, 1, T[3], 0.9)         # collar
    elif look.top_style == "fatigues":
        cv.rect(sx + ox + 4, ty + oy, 4, 1, T[3], 0.9)         # collar
        cv.rect(sx + ox + 1, ty + oy, 3, 1, T[0], 0.9)         # webbing over the shoulder
    elif look.top_style == "hivis":
        cv.rect(sx + ox + 4, ty + oy - 1, 4, 2, T[3], 0.9)     # a high collar
    elif look.top_style == "jacket":
        cv.rect(sx + ox + 4, ty + oy - 1, 4, 2, P.WAX_COLLAR, 0.9)   # the cord collar
    elif coat:
        cv.rect(sx + ox + 5, ty + oy - 2, 3, 3, T[2], 0.95)    # the collar turned up
        cv.px(sx + ox + 7, ty + oy - 2, T[3], 0.95)
        cv.rect(sx + ox + 1, ty + oy, 4, 1, T[3], 0.9)         # an epaulette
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


def _kid_head(cv, look, x0, y0, tilt, mouth_open):
    """Jamie's head: a nine-year-old's, so it has to read at 7x8. A rounder
    face lit wider, a tall dark eye, a cheek, a button nose, a small chin,
    and his fringe always in his eyes. Hood up, the hood sits back off his
    face (a wide opening, the fringe poking out under its peak)."""
    S, H, T = look.skin, look.hair, look.top
    hood = look.hair_style == "hood"
    cv.rect(x0, y0 + 2, 7, 8, S[1], 0.85)
    cv.rect(x0, y0 + 2, 2, 7, S[0], 0.7)                  # back of the head in shade
    cv.rect(x0 + 4, y0 + 3, 3, 5, S[2], 0.9)              # the lit face, wide: young
    cv.rect(x0 + 2, y0 + 9, 4, 1, S[0], 0.6)              # a small round chin
    if 0 <= x0 + 6 < cv.w and 0 <= y0 + 9 < cv.h:
        cv.c[y0 + 9][x0 + 6] = None                       # ...that doesn't jut
    cv.px(x0 + 2, y0 + 6, S[0], 0.6)                      # ear
    cv.rect(x0 + 5, y0 + 5 + tilt, 1, 2, (14, 12, 12), 0.5)   # a tall dark eye
    cv.px(x0 + 6, y0 + 7 + tilt, (178, 136, 122), 0.8)    # the cheek, a little colour
    cv.px(x0 + 7, y0 + 6 + tilt, S[2], 0.9)              # a button nose
    if mouth_open:
        cv.rect(x0 + 5, y0 + 8, 2, 1, (20, 8, 8), 0.3)
    else:
        cv.px(x0 + 6, y0 + 8, S[0], 0.6)
    cv.rect(x0 + 2, y0 + 10, 3, 1, S[0], 0.6)             # neck
    if not hood:
        # A mop that needs cutting: tufts on top, the back over his collar,
        # the fringe down to his eyes with the light catching its ends.
        cv.rect(x0 - 1, y0, 8, 3, H[1], 0.9)
        cv.rect(x0 - 1, y0 + 3, 3, 4, H[1], 0.9)
        cv.rect(x0, y0, 5, 1, H[2], 0.95)
        for dx in (1, 4):
            cv.px(x0 + dx, y0 - 1, H[1], 0.95)
        cv.px(x0 + 2, y0 - 1, H[2], 0.95)
        cv.rect(x0 + 3, y0 + 3, 3, 1, H[1], 0.9)          # the fringe
        cv.px(x0 + 6, y0 + 3, H[2], 0.9)
        cv.px(x0 + 4, y0 + 4, H[0], 0.9)                  # a strand over the brow
        return
    # The hood up: over the crown and down his back, peaked a little over
    # his brow; the face opening is wide so his face shows.
    for y in range(y0 - 1, y0 + 10):
        if y == y0 - 1:
            back, front = x0, x0 + 5                      # a rounded crown
        elif y <= y0 + 1:
            back, front = x0 - 2, x0 + 6                  # over the top, peaked forward
        elif y == y0 + 2:
            back, front = x0 - 2, x0 + 2
        else:
            back, front = x0 - 2, x0                      # down the back; the face open
        for x in range(back, front + 1):
            col = T[1] if x < x0 + 1 else T[2]
            if y == y0 + 9:
                col = T[0]                                # where it sits on his shoulders
            cv.px(x, y, col, 0.9)
        if y >= y0:
            cv.px(front + 1, y, T[3], 0.95)               # the rim
    cv.rect(x0 + 3, y0 + 2, 3, 1, H[1], 0.9)              # fringe under the peak
    cv.px(x0 + 6, y0 + 2, H[2], 0.9)
    cv.px(x0 + 4, y0 + 3, H[1], 0.9)


def _head(cv, look, top, cx, ox, oy, tilt=0, mouth_open=False, hair_swing=0):
    """A head facing right: skin block, jaw shadow, eye, brow, nose, ear, hair."""
    S, H = look.skin, look.hair
    x0, y0 = int(round(cx - 3)) + ox, int(round(top)) + oy
    if look.top_style == "big_hoodie":          # Jamie (hood up or down)
        _kid_head(cv, look, x0, y0, tilt, mouth_open)
        return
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
    if look.lined:
        cv.px(x0 + 5, y0 + 7, S[0], 0.6)                  # a hard line down from the nose
        cv.px(x0 + 4, y0 + 5, S[0], 0.6)                  # crow's feet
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
    elif look.hair_style == "kid":
        # A mop that needs cutting: tufts on top, a fringe in his eyes.
        cv.rect(x0 - 1, y0, 8, 3, H[1], 0.9)
        cv.rect(x0 - 1, y0 + 3, 3, 3, H[1], 0.9)
        cv.rect(x0, y0, 4, 1, H[2], 0.95)
        for dx in (1, 4):
            cv.px(x0 + dx, y0 - 1, H[1], 0.95)
        cv.px(x0 + 4, y0 + 3, H[1], 0.9)
        cv.px(x0 + 5, y0 + 3, H[0], 0.9)
    elif look.hair_style == "hood":
        # The hood up: it swallows the back and top of his head, peaks a little
        # over his brow, and the face peeps out of the front with the rim
        # catching the light.
        T = look.top
        for y in range(y0 - 1, y0 + 10):
            if y == y0 - 1:
                back, front = x0, x0 + 5            # a rounded crown
            elif y <= y0 + 1:
                back, front = x0 - 2, x0 + 6        # over the top, peaked forward
            elif y == y0 + 2:
                back, front = x0 - 2, x0 + 3
            else:
                back, front = x0 - 2, x0 + 1        # down the back; the face is open
            for x in range(back, front + 1):
                col = T[1] if x < x0 + 1 else T[2]
                if y == y0 + 9:
                    col = T[0]                      # where it sits on his shoulders
                cv.px(x, y, col, 0.9)
            if y >= y0:
                cv.px(front + 1, y, T[3], 0.95)     # the rim
        cv.px(x0 + 4, y0 + 3, H[1], 0.9)            # fringe poking out
    elif look.hair_style == "helmet":
        # A combat helmet: a dome down to the brow at the front and over the
        # ears at the back, a lip all round, a chin strap. Dark hair under it.
        M = look.hat
        cv.rect(x0 - 1, y0 + 3, 2, 2, H[1], 0.9)            # hair at the nape
        rows = {y0 - 2: (x0 + 1, x0 + 5), y0 - 1: (x0 - 1, x0 + 7), y0: (x0 - 2, x0 + 8),
                y0 + 1: (x0 - 2, x0 + 8), y0 + 2: (x0 - 2, x0 + 8), y0 + 3: (x0 - 3, x0 + 9)}
        for y, (a, b) in rows.items():
            for x in range(a, b + 1):
                col = M[1]
                if x <= a + 1:
                    col = M[0]                               # the far side
                elif y <= y0 and x >= b - 3:
                    col = M[2]                               # lit from above and in front
                if y == y0 + 3:
                    col = M[0] if x < x0 + 6 else M[1]       # the lip
                cv.px(x, y, col, 0.95 - (y - y0 + 2) * 0.03)
        cv.px(x0 + 2, y0 - 1, M[0], 0.9)                    # the net cover, a few knots
        cv.px(x0 + 5, y0 + 1, M[0], 0.9)
        for y in range(y0 + 4, y0 + 10):
            cv.px(x0 + 3, y, M[0], 0.6)                     # the chin strap
    elif look.hair_style == "cap":
        # A peaked officer's cap: crown tipped up at the front, a red band,
        # a black glossy peak that shades his eyes. Grey hair cropped under it.
        C = look.hat
        cv.rect(x0 - 1, y0 + 2, 2, 4, H[1], 0.9)            # grey at the back
        cv.px(x0 + 2, y0 + 4, H[2], 0.9)                    # and the temple
        cv.px(x0 + 2, y0 + 5, H[1], 0.9)
        for x in range(x0 + 1, x0 + 9):
            cv.px(x, y0 - 2, C[2] if x > x0 + 4 else C[1], 0.97)   # the crown's top
        for x in range(x0 - 1, x0 + 9):
            cv.px(x, y0 - 1, C[0] if x < x0 + 1 else C[1], 0.95)
        for x in range(x0 - 1, x0 + 8):
            cv.px(x, y0, C[0] if x < x0 + 1 else C[1], 0.93)
        for x in range(x0 - 1, x0 + 8):
            cv.px(x, y0 + 1, P.RED[0] if x < x0 + 2 else P.RED[1], 0.92)   # the red band
        cv.px(x0 + 5, y0 - 1, (120, 118, 110), 0.97)        # the badge
        for x in range(x0 + 3, x0 + 10):
            cv.px(x, y0 + 2, C[0], 0.96)                    # the peak
        cv.px(x0 + 8, y0 + 2, C[2], 0.98)                   # its gloss
        for x in range(x0 + 4, x0 + 7):
            cv.px(x, y0 + 3, S[0], 0.7)                     # its shadow over his eyes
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
    elif kind == "paper":
        # His drawing: a sheet of paper, felt-tip scribbles on it.
        x, y = int(hx) - 1, int(hy) - 6
        cv.rect(x, y, 6, 7, (150, 146, 136), 0.95)
        cv.px(x + 1, y + 2, (60, 66, 92), 0.95)
        cv.px(x + 3, y + 2, (60, 66, 92), 0.95)
        cv.px(x + 4, y + 4, (120, 40, 36), 0.95)
        cv.rect(x + 1, y + 5, 4, 1, (70, 96, 60), 0.95)
    elif kind == "phone":
        # Your phone: a dark slab, its edge catching the screen's glow.
        cv.rect(int(hx) - 1, int(hy) - 3, 2, 5, (26, 27, 30), 0.9)
        cv.px(int(hx), int(hy) - 3, (96, 102, 112), 0.95)
    elif kind in ("rifle", "pistol"):
        # Held at the front grip (the hand), pointing along `angle`. A rifle:
        # stock and receiver behind the hand, magazine under, barrel ahead.
        # A pistol: the grip down from the hand, the slide ahead.
        G = P.GUNMETAL
        dx, dy = math.cos(angle), math.sin(angle)
        nx, ny = -dy, dx                                  # "under" the gun
        if kind == "rifle":
            span = range(-12, 11)
        else:
            span = range(-1, 5)
        for i in span:
            X, Y = hx + dx * i, hy + dy * i
            thick = 1 if (kind == "rifle" and i >= 4) else 2
            top = G[2] if (i % 4 and i < 4) or kind == "pistol" else G[1]
            cv.px(int(round(X - nx)), int(round(Y - ny)), top, 0.95)
            if thick == 2:
                cv.px(int(round(X)), int(round(Y)), G[0] if i > -7 else G[1], 0.9)
        if kind == "rifle":
            for j in range(1, 4):                         # the magazine, curved forward
                cv.px(int(round(hx - dx * 4 + nx * j + dx * (j // 2))),
                      int(round(hy - dy * 4 + ny * j + dy * (j // 2))), G[1], 0.85)
            cv.px(int(round(hx + dx * 8 - nx * 2)), int(round(hy + dy * 8 - ny * 2)), G[1], 0.95)   # front sight
        else:
            for j in range(1, 3):                         # the grip
                cv.px(int(round(hx + nx * j - dx)), int(round(hy + ny * j - dy)), G[1], 0.85)
    elif kind == "brick":
        cv.rect(int(hx) - 2, int(hy) - 3, 5, 3, P.BRICK[2], 0.85)
        cv.px(int(hx) + 2, int(hy) - 3, P.BRICK[4], 0.9)


def scale_pose(p, s):
    """A pose written for an adult, shrunk about the feet for a child of size s
    (0.72 = Jamie). The head keeps most of its size: children's heads are big.
    Joints given as <name>_px are already in final frame pixels (the hand that
    has to meet yours in hold_walk) and are not scaled."""
    def sc(q):
        return (24 + (q[0] - 24) * s, FLOOR - (FLOOR - q[1]) * s)
    q = dict(p)
    for key in ("hip", "back_foot", "front_foot", "back_hand", "front_hand"):
        if p.get(key):
            q[key] = sc(p[key])
        if p.get(key + "_px"):
            q[key] = p[key + "_px"]
    q["top"] = FLOOR - (FLOOR - p["top"]) * s
    head_top = p.get("head_top", p["top"] - 12)
    # A child's head stays big; a tall adult's (Marsh) scales with him.
    q["head_top"] = q["top"] - (p["top"] - head_top) * (0.85 if s < 1.0 else 1.0)
    q["lean"] = p.get("lean", 0.0) * s
    q["head_fwd"] = p.get("head_fwd", 0.0) * s
    return q


def _sleeve(cv, shoulder, elbow, hand, cols, cuff, bare, skin, O):
    """An arm lost in an oversized sleeve: baggy to the wrist, the cuff over
    the hand (and flapping past it when `cuff`). `bare`: the hand pokes out."""
    limb(cv, O(shoulder), O(elbow), 3, cols)
    limb(cv, O(elbow), O(hand), 2, cols)
    hx, hy = O(hand)
    if bare:
        cv.rect(int(round(hx)), int(round(hy)) - 1, 2, 2, skin[1], 0.8)
        return
    cv.rect(int(round(hx)) - 1, int(round(hy)) - 1, 2, 2, cols[0], 0.8)
    if cuff:
        dx, dy = hand[0] - elbow[0], hand[1] - elbow[1]
        ln = math.hypot(dx, dy) or 1.0
        cv.px(int(round(hx + dx / ln * 2)), int(round(hy + dy / ln * 2)), cols[0], 0.8)


def draw_pose(cv, look, ox, oy, p, rng):
    """One frame. p: dict of joints in frame coords (see the pose builders)."""
    s = look.size
    if s != 1.0:
        p = scale_pose(p, s)
    big = look.top_style == "big_hoodie"
    LEG, ARM = 9.0 * s, 6.0 * s
    lw = 4 if s > 0.85 else 3
    small = s < 0.85
    hip = p["hip"]
    lean = p.get("lean", 0.0)
    top = p["top"]
    shoulder_f = (hip[0] + lean + 1.5 * s, top + 2 * s)
    shoulder_b = (hip[0] + lean - 1.5 * s, top + 2 * s)
    dark_legs = [mix(c, (0, 0, 0), 0.32) for c in look.legs]
    dark_shoes = [mix(c, (0, 0, 0), 0.32) for c in look.shoes]
    dark_top = [mix(c, (0, 0, 0), 0.3) for c in look.top[:3]]
    dark_skin = [mix(c, (0, 0, 0), 0.25) for c in look.skin]

    def O(q):
        return (q[0] + ox, q[1] + oy)

    hands = look.hands or look.skin
    dark_hands = [mix(c, (0, 0, 0), 0.25) for c in hands]
    # A rifle slung across the back, muzzle up behind the shoulder.
    if p.get("sling"):
        _item(cv, "rifle", (hip[0] + lean * 0.5 - 3, top + 8), -1.95, ox, oy)

    # Back arm, back leg (darker, behind the body).
    if p.get("back_hand"):
        hb = p["back_hand"]
        eb = ik(shoulder_b, hb, ARM, ARM, p.get("back_elbow", -1))
        if big:
            _sleeve(cv, shoulder_b, eb, hb, dark_top, p.get("cuff", False), False, dark_skin, O)
        elif look.long_sleeves:
            limb(cv, O(shoulder_b), O(eb), 3, dark_top)
            limb(cv, O(eb), O(hb), 2, dark_top)
            cv.rect(int(round(hb[0])) + ox - 1, int(round(hb[1])) + oy - 1, 2, 2, dark_hands[1], 0.8)
        else:
            limb(cv, O(shoulder_b), O(eb), 3, dark_top)
            limb(cv, O(eb), O(hb), 2, dark_skin)
        if p.get("item_hand") == "back":
            _item(cv, p["item"], hb, p.get("item_angle", 0.0), ox, oy)
    bf = p["back_foot"]
    k = ik(hip, bf, LEG, LEG, p.get("back_knee", 1))
    limb(cv, O(hip), O(k), lw, dark_legs)
    limb(cv, O(k), O(bf), lw, dark_legs)
    if p.get("torn_leg") == "back":
        limb(cv, O(lerp2(k, bf, 0.55)), O(bf), 3, dark_skin)
    _shoe(cv, O(bf), dark_shoes, small=small, boots=look.boots)

    def front_leg():
        ff = p["front_foot"]
        k = ik(hip, ff, LEG, LEG, p.get("front_knee", 1))
        limb(cv, O(hip), O(k), lw, look.legs)
        limb(cv, O(k), O(ff), lw, look.legs)
        if p.get("torn_leg") == "front":
            limb(cv, O(lerp2(k, ff, 0.55)), O(ff), 3, look.skin)
        _shoe(cv, O(ff), look.shoes, small=small, boots=look.boots)

    # Torso, front leg, head. (A hoodie that's too big, or a greatcoat, hangs
    # over both legs.)
    over = big or look.top_style == "coat"
    if over:
        front_leg()
    _torso(cv, look, top, hip, lean, ox, oy, rng)
    if not over:
        front_leg()
    head_cx = hip[0] + lean + 1 + p.get("head_fwd", 0.0)
    _head(cv, look, p.get("head_top", top - 12), head_cx, ox, oy, p.get("tilt", 0),
          p.get("mouth", False), p.get("hair_swing", 0))
    # Front arm last: over the body.
    if p.get("front_hand"):
        hf = p["front_hand"]
        ef = ik(shoulder_f, hf, ARM, ARM, p.get("front_elbow", -1))
        if big:
            # The near sleeve gets the darkest tone on its shaded side, so the arm
            # still reads against a body the same colour.
            _sleeve(cv, shoulder_f, ef, hf, (look.top[0], look.top[2], look.top[3]), p.get("cuff", False),
                    p.get("bare_hand", False), look.skin, O)
        elif look.long_sleeves:
            limb(cv, O(shoulder_f), O(ef), 3, look.top[1:4])
            limb(cv, O(ef), O(hf), 2, look.top[1:4])
            if look.armband:
                # The line's red armband, round the near upper arm.
                limb(cv, O(lerp2(shoulder_f, ef, 0.38)), O(lerp2(shoulder_f, ef, 0.72)), 3, P.RED[0:3])
            cv.rect(int(round(hf[0])) + ox - 1, int(round(hf[1])) + oy - 1, 2, 2, hands[1], 0.8)
        else:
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


# Where your hand and Jamie's meet when you hold hands (frame pixels), and how
# far behind you he walks to make it line up (his hand is JAMIE_HAND[0] - 24 in
# front of him, yours 24 - HOLD_HAND[0] behind you).
HOLD_HAND = (16, 29)
JAMIE_HAND = (31, 29)
HOLD_GAP = (JAMIE_HAND[0] - 24) + (24 - HOLD_HAND[0])
# Kneeling by him (ch2): your hand on the road, on his (his dead pose's hand
# is 10 px ahead of his middle, so you kneel KNEEL_HAND[0] - 24 + 10 px from
# him, facing him).
KNEEL_HAND = (36, 45)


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
    # Holding Jamie's hand: your back arm reaches down and behind to him.
    # HOLD_HAND is where the two hands meet in the frame; Jamie's sheet puts
    # his hand on the same pixel when he stands HOLD_GAP px behind you.
    A["hold_idle"] = ([stand(b, back_hand=HOLD_HAND, back_elbow=1) for b in (0, 0, 1, 1)], 3, True)
    A["hold_walk"] = ([dict(f, back_hand=HOLD_HAND, back_elbow=1) for f in walk], 9, True)
    # Held back by soldiers: straining forward, reaching for him.
    A["reach_out"] = ([
        stand(0, lean=7.0, head_fwd=2.0, back_foot=(12, FLOOR), front_foot=(30, FLOOR),
              back_hand=(37, 21), front_hand=(39, 20), mouth=True),
        stand(1, lean=8.0, head_fwd=2.5, back_foot=(12, FLOOR), front_foot=(31, FLOOR),
              back_hand=(38, 23), front_hand=(40, 21), mouth=True),
    ], 4, True)
    # Your phone (ch2 on): looking at the screen, then at your ear. Standing
    # and crouched (you call from wherever you are; standing up would be a
    # second decision).
    A["phone_look"] = ([stand(b, head_fwd=1.0, tilt=1, back_hand=(28, 24), front_hand=(30, 22),
                              item="phone", item_hand="front") for b in (0, 0, 1, 1)], 2, True)
    A["phone"] = ([stand(b, head_fwd=0.5, back_hand=(22, 30 + b), front_hand=(25, 12), front_elbow=1,
                         item="phone", item_hand="front") for b in (0, 0, 1, 1)], 2, True)
    A["phone_look_crouch"] = ([crouched(head_fwd=1.0, tilt=1, back_hand=(29, 32), front_hand=(32, 30),
                                        item="phone", item_hand="front")], 1, True)
    A["phone_crouch"] = ([crouched(head_fwd=0.5, front_hand=(27, 23), front_elbow=1,
                                   item="phone", item_hand="front")], 1, True)
    # On your knees in the road.
    A["kneel"] = ([
        dict(hip=(23, 36), top=24, head_top=13, lean=2.0, back_foot=(16, FLOOR), front_foot=(30, FLOOR),
             back_hand=(24, 34), front_hand=(28, 36)),
        dict(hip=(23, 36), top=25, head_top=14, lean=2.5, head_fwd=0.5, back_foot=(16, FLOOR), front_foot=(30, FLOOR),
             back_hand=(24, 35), front_hand=(28, 36), tilt=1),
    ], 0.7, True)
    # Holding his hand one last time (ch2): on your knees by him, bent over,
    # the front arm down to the road where his hand is (KNEEL_HAND).
    A["kneel_hold"] = ([
        dict(hip=(22, 36), top=26, head_top=15, lean=4.0, head_fwd=1.5, tilt=1, back_foot=(15, FLOOR),
             front_foot=(29, FLOOR), back_hand=(27, 36), front_hand=KNEEL_HAND),
        dict(hip=(22, 36), top=26, head_top=16, lean=4.5, head_fwd=1.5, tilt=1, back_foot=(15, FLOOR),
             front_foot=(29, FLOOR), back_hand=(27, 37), front_hand=KNEEL_HAND),
    ], 0.5, True)
    return A


def jamie_anims():
    """Jamie (9). The same rig at size 0.72 (scale_pose), fidgety, the sleeves
    flapping. Poses are written at adult scale like everyone else's."""
    P_ = player_anims()
    A = {}
    A["idle"] = ([stand(0), stand(0), stand(1), stand(1, head_fwd=-1.0), stand(0, head_fwd=-1.5),
                  stand(0)], 3, True)
    walk = [dict(f, cuff=(i % 2 == 0)) for i, f in enumerate(P_["walk"][0])]
    A["walk"] = (walk, 11, True)
    A["run"] = ([dict(f, cuff=True) for f in P_["run"][0]], 14, True)
    for k in ("crouch", "crouch_walk", "huddle", "climb", "mantle", "hurt", "dead"):
        A[k] = P_[k]
    # Hand in hand: his front hand up to yours (final pixels, not scaled).
    A["hold_idle"] = ([stand(b, front_hand_px=JAMIE_HAND, bare_hand=True) for b in (0, 0, 1, 1)], 3, True)
    A["hold_walk"] = ([dict(f, front_hand_px=JAMIE_HAND, bare_hand=True) for f in walk], 9, True)
    # Shoving you clear: wind up, both arms out, all his weight behind it.
    A["shove"] = ([
        stand(0, lean=-2.0, back_hand=(27, 25), front_hand=(29, 24)),
        stand(1, lean=7.0, head_fwd=2.0, back_hand=(37, 24), front_hand=(39, 23), back_foot=(14, FLOOR),
              front_foot=(31, FLOOR), cuff=True),
        stand(1, lean=6.0, head_fwd=2.0, back_hand=(37, 25), front_hand=(39, 24), back_foot=(14, FLOOR),
              front_foot=(31, FLOOR)),
        stand(0, lean=2.0, back_hand=(26, 29), front_hand=(29, 28)),
    ], 12, False)
    # Scratched: a flinch, then the arm held in close where you can't see it.
    A["flinch"] = ([
        stand(0, lean=-3.0, head_fwd=-1.0, back_hand=(19, 23), front_hand=(21, 27)),
        stand(1, lean=-2.0, back_hand=(20, 27), front_hand=(21, 29)),
    ], 8, False)
    A["hide_arm"] = ([stand(b, back_hand=(19, 32), front_hand=(21, 31), front_elbow=1) for b in (0, 1)], 2, True)
    # Looking up at someone (at the checkpoint).
    A["look_up"] = ([stand(0, tilt=-1, lean=-1.0, back_hand=(19, 32), front_hand=(21, 31), front_elbow=1),
                     stand(1, tilt=-1, lean=-1.0, back_hand=(19, 32), front_hand=(21, 31), front_elbow=1)], 1.5, True)
    # "look at this": the drawing held up to show you.
    A["show"] = ([stand(b, back_hand=(30, 22), front_hand=(31, 21), item="paper", item_hand="front")
                  for b in (0, 1)], 2, True)
    # On his knees on the floor, drawing.
    A["draw"] = ([dict(hip=(21, 40), top=29, head_top=17, lean=4.0, tilt=1, back_foot=(14, FLOOR),
                       front_foot=(16, FLOOR), back_knee=1, front_knee=1,
                       back_hand=(29, 43), front_hand=(31 + dx, 44)) for dx in (0, 2, 1)], 3, True)
    # Hide-and-seek: face to the wall, both hands over his eyes, bobbing on
    # each number.
    A["count"] = ([stand(b, lean=1.0, head_fwd=1.0, tilt=1, back_hand=(28, 11), front_hand=(29, 10), bare_hand=True)
                   for b in (0, 1)], 2, True)
    # The megaphone impression: chin up, hands cupped round his mouth, the
    # mouth going on every word.
    A["shout"] = ([stand(0, lean=-1.5, tilt=-1, back_hand=(28, 14), front_hand=(30, 12), mouth=m, bare_hand=True)
                   for m in (True, False, True, True)], 4, True)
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


def soldier_anims():
    """One of the line's soldiers. Scripted only (no soldier AI until ch3):
    standing guard, walking, aiming, holding you back, checking Jamie's arm."""
    P_ = player_anims()
    # The rifle held low across the body, muzzle down and forward.
    low = dict(back_hand=(24, 28), front_hand=(28, 31), item="rifle", item_hand="front", item_angle=0.55)
    A = {}
    A["idle"] = ([stand(b, **low) for b in (0, 0, 1, 1)], 2, True)
    walk = []
    for f in P_["walk"][0]:
        b = f["hip"][1] - 29
        walk.append(dict(f, back_hand=(24, 28 + b), front_hand=(28, 31 + b), item="rifle",
                         item_hand="front", item_angle=0.55, hair_swing=0))
    A["walk"] = (walk, 8, True)
    A["run"] = ([dict(f, back_hand=(25, 26 + f["hip"][1] - 29), front_hand=(30, 28 + f["hip"][1] - 29),
                      item="rifle", item_hand="front", item_angle=0.4, hair_swing=0)
                 for f in P_["run"][0]], 12, True)
    # Shouldered: the stock at the shoulder, cheek down to it, level.
    A["aim"] = ([stand(0, lean=1.0, head_fwd=1.0, back_foot=(19, FLOOR), front_foot=(29, FLOOR),
                       back_hand=(26, 21), front_hand=(32, 21), back_elbow=-1, front_elbow=-1,
                       item="rifle", item_hand="front", item_angle=0.0)], 1, True)
    # Holding you back from behind: weight back, both hands on you. The rifle
    # slung. Two frames of straining.
    A["restrain"] = ([
        stand(0, lean=-3.0, back_foot=(15, FLOOR), front_foot=(28, FLOOR), back_hand=(33, 24),
              front_hand=(35, 25), back_elbow=1, front_elbow=1, sling=True),
        stand(1, lean=-4.0, back_foot=(14, FLOOR), front_foot=(28, FLOOR), back_hand=(32, 25),
              front_hand=(34, 26), back_elbow=1, front_elbow=1, sling=True),
    ], 5, True)
    # In front of you, pushing you back: leaning in, arms out.
    A["push"] = ([
        stand(1, lean=5.0, head_fwd=1.5, back_foot=(14, FLOOR), front_foot=(30, FLOOR),
              back_hand=(35, 22), front_hand=(37, 24), sling=True),
        stand(1, lean=6.0, head_fwd=2.0, back_foot=(14, FLOOR), front_foot=(30, FLOOR),
              back_hand=(36, 23), front_hand=(38, 25), sling=True),
    ], 5, True)
    # Bent to a child's height, pulling a sleeve up: checking for bites.
    A["inspect"] = ([
        stand(1, hip=(23, 30), top=19, head_top=8, lean=5.0, head_fwd=2.0, tilt=1,
              back_hand=(33, 32), front_hand=(36, 34), sling=True),
        stand(1, hip=(23, 30), top=19, head_top=8, lean=5.0, head_fwd=2.0, tilt=1,
              back_hand=(32, 33), front_hand=(37, 33), sling=True),
    ], 2, True)
    # Pointing someone on (the evacuation, "keep moving").
    A["point"] = ([stand(0, back_hand=(24, 30), front_hand=(39, 17), front_elbow=-1, sling=True)], 1, True)
    # Ch3 on, on his own at night: at the ready, the rifle up at chest height
    # and nearly level, so the light clamped under its barrel (the torch,
    # Soldier.TORCH_AT) throws its beam ahead of him. Standing, walking, running.
    ready = dict(item="rifle", item_hand="front", item_angle=0.12, hair_swing=0)
    A["ready_idle"] = ([stand(b, back_hand=(24, 26 + b), front_hand=(31, 27 + b), back_elbow=-1, **ready)
                        for b in (0, 0, 1, 1)], 2, True)
    A["ready_walk"] = ([dict(f, back_hand=(24, 26 + f["hip"][1] - 29), front_hand=(31, 27 + f["hip"][1] - 29),
                             back_elbow=-1, **ready) for f in P_["walk"][0]], 8, True)
    A["ready_run"] = ([dict(f, back_hand=(25, 25 + f["hip"][1] - 29), front_hand=(31, 26 + f["hip"][1] - 29),
                            back_elbow=-1, **ready) for f in P_["run"][0]], 12, True)
    # The shot: the kick up off the aim, then settling back onto it.
    shoulder = dict(back_foot=(19, FLOOR), front_foot=(29, FLOOR), back_elbow=-1, front_elbow=-1,
                    item="rifle", item_hand="front")
    A["fire"] = ([
        stand(0, lean=0.0, head_fwd=0.5, back_hand=(25, 20), front_hand=(31, 19), item_angle=-0.22, **shoulder),
        stand(0, lean=0.5, head_fwd=1.0, back_hand=(26, 21), front_hand=(32, 20), item_angle=-0.08, **shoulder),
        stand(0, lean=1.0, head_fwd=1.0, back_hand=(26, 21), front_hand=(32, 21), item_angle=0.0, **shoulder),
    ], 14, False)
    return A


def marsh_anims():
    """Commander Marsh. Hands behind his back; one-handed with the sidearm,
    arm straight out. He never hurries."""
    P_ = player_anims()
    behind = dict(back_hand=(19, 30), front_hand=(20, 31), back_elbow=-1, front_elbow=-1)
    A = {}
    A["idle"] = ([stand(b, lean=-0.5, **behind) for b in (0, 0, 0, 1)], 1.5, True)
    # Measured steps, a shorter stride than yours, hands still behind his back.
    walk = []
    for f in P_["walk"][0]:
        bf, ff = f["back_foot"], f["front_foot"]
        walk.append(dict(f, back_foot=(24 + (bf[0] - 24) * 0.8, bf[1]), front_foot=(24 + (ff[0] - 24) * 0.8, ff[1]),
                         lean=-0.5, hair_swing=0, back_hand=(19, 30 + f["hip"][1] - 29),
                         front_hand=(20, 31 + f["hip"][1] - 29), back_elbow=-1, front_elbow=-1))
    A["walk"] = (walk, 6, True)
    gun = dict(item="pistol", item_hand="front")
    A["aim"] = ([stand(0, lean=0.5, back_hand=(19, 30), back_elbow=-1, front_hand=(37, 20), front_elbow=-1,
                       item_angle=0.0, **gun)], 1, True)
    # The shot: the kick, then the arm settling back.
    A["fire"] = ([
        stand(0, lean=-0.5, back_hand=(19, 30), back_elbow=-1, front_hand=(36, 18), front_elbow=-1,
              item_angle=-0.4, **gun),
        stand(0, lean=0.0, back_hand=(19, 30), back_elbow=-1, front_hand=(37, 19), front_elbow=-1,
              item_angle=-0.12, **gun),
        stand(0, lean=0.5, back_hand=(19, 30), back_elbow=-1, front_hand=(37, 20), front_elbow=-1,
              item_angle=0.0, **gun),
    ], 10, False)
    # Lowering it, and it stays down by his side.
    A["lower"] = ([
        stand(0, back_hand=(19, 30), back_elbow=-1, front_hand=(33, 26), front_elbow=-1, item_angle=0.7, **gun),
        stand(0, back_hand=(19, 30), back_elbow=-1, front_hand=(28, 31), item_angle=1.35, **gun),
    ], 4, False)
    return A


# --------------------------------------------------------------------- sheet
def build_sheet(name, look, anims, extra=None):
    rows = len(anims)
    cv = Canvas(FW * COLS, FH * rows)
    meta = {"frame": [FW, FH], "columns": COLS, "anims": {}}
    meta.update(extra or {})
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
    # hold_gap: how far behind you Jamie stands for the hands to meet.
    build_sheet("jamie", JAMIE, jamie_anims(), {"hold_gap": HOLD_GAP})
    build_sheet("jamie_hood", JAMIE_HOOD, jamie_anims(), {"hold_gap": HOLD_GAP})
    build_sheet("zombie_a", ZOMBIE_A, zombie_anims())
    build_sheet("zombie_hivis", ZOMBIE_HIVIS, zombie_anims())
    build_sheet("zombie_farm", ZOMBIE_FARM, zombie_anims())
    build_sheet("zombie_line", ZOMBIE_LINE, zombie_anims())
    build_sheet("soldier_a", SOLDIER_A, soldier_anims())
    build_sheet("soldier_b", SOLDIER_B, soldier_anims())
    build_sheet("marsh", MARSH, marsh_anims())
    Z = zombie_anims()
    build_sheet("raider_a", RAIDER_A, {"idle": ([stand(b) for b in (0, 0, 1, 1)], 2, True), "dead": Z["dead"]})
