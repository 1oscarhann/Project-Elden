"""Close-ups, at native resolution: Marsh's face, for beat (e), and Jamie's
drawing, for beat (a).

Adapted from Night Shift's ending (tools/ending_paint.py): 1 texel = 1 screen
pixel, never scaled. A drawing is a HEIGHT FIELD (px of relief), a MATERIAL
per pixel and a few hand-placed pixels. The light is NOT baked in: the
close-up is lit at runtime by the floodlight alone, through the normal map,
stepped into 4 flat bands by a light() shader (scenes/closeup/). So the
albedo is flat per material, darker in the creases and lighter on edges
that stand proud (cavity), and the normal map carries the forms. As the
light moves, it moves across his face in bands.

Standard library only (like the rest of tools/art). Writes, per drawing:
  art/closeup/<name>.png      albedo
  art/closeup/<name>_n.png    normals from the relief (core.save's convention)
  art/closeup/<name>_s.png    specular: rgb = how much, a = how tight
  art/closeup/<name>.tres     CanvasTexture with all three
"""
import math
import os

from .core import ART, _write_png
from . import palette as P


# ---------------------------------------------------------------- materials
class Mat:
    """Albedo tones: crease, base, edge. spec: how wet / glossy (0..1)."""

    def __init__(self, dark, base, light, spec=0.0, shine=0.2):
        self.tones = (dark, base, light)
        self.spec, self.shine = spec, shine


MATS = {
    "skin": Mat((96, 82, 76), (150, 134, 124), (178, 166, 156), 0.25, 0.3),
    "scar": (Mat((140, 118, 110), (176, 160, 150), (194, 182, 172), 0.35, 0.4)),
    "lip": Mat((96, 66, 66), (128, 94, 92), (146, 114, 110), 0.45, 0.5),
    "mouth": Mat((22, 10, 10), (34, 14, 14), (48, 22, 22), 0.6, 0.5),
    "eye": Mat((140, 138, 130), (188, 186, 178), (206, 204, 196), 1.0, 0.9),
    "hair": Mat((66, 66, 64), (108, 106, 102), (144, 142, 136), 0.2, 0.3),
    "brow": Mat((58, 58, 56), (92, 90, 86), (120, 118, 112), 0.1, 0.2),
    "cap": Mat((14, 15, 16), (28, 29, 31), (44, 45, 48), 0.1, 0.2),
    "band": Mat(P.RED[0], P.RED[1], P.RED[2], 0.1, 0.2),
    "peak": Mat((6, 6, 7), (14, 14, 16), (34, 35, 38), 1.0, 0.95),
    "metal": Mat((70, 66, 56), (120, 112, 92), (168, 160, 134), 0.9, 0.8),
    "coat": Mat((13, 14, 15), (25, 26, 28), (38, 39, 41), 0.05, 0.1),
    "shirt": Mat((22, 24, 26), (36, 38, 40), (50, 52, 54), 0.05, 0.1),
    # Jamie's drawing: paper, wax crayon (a little shiny), his thumbs and cuffs.
    "paper": Mat((176, 172, 160), (198, 194, 182), (212, 208, 196), 0.0, 0.1),
    "cr_yellow": Mat((196, 162, 70), (214, 182, 84), (228, 198, 104), 0.35, 0.4),
    "cr_red": Mat(P.RED[1], P.RED[2], P.RED[3], 0.35, 0.4),
    "cr_green": Mat((70, 98, 64), (84, 116, 76), (100, 132, 90), 0.35, 0.4),
    "cr_blue": Mat((70, 88, 118), (86, 106, 140), (104, 124, 156), 0.35, 0.4),
    "cr_brown": Mat((86, 60, 44), (104, 74, 54), (122, 90, 68), 0.35, 0.4),
    "cr_grey": Mat((62, 64, 68), (78, 80, 86), (96, 98, 104), 0.35, 0.4),
    "cr_peach": Mat((180, 132, 108), (200, 152, 126), (214, 170, 146), 0.35, 0.4),
    "cr_black": Mat((26, 26, 28), (36, 36, 40), (52, 52, 56), 0.4, 0.4),
    "kid_skin": Mat((150, 112, 94), (184, 146, 126), (204, 170, 150), 0.2, 0.3),
    "hood": Mat((150, 124, 58), (186, 156, 76), (206, 178, 98), 0.05, 0.1),
}


# ------------------------------------------------------------------- relief
class Relief:
    """A drawing: height (px), material name and hand-placed pixels."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.hg = [[0.0] * w for _ in range(h)]
        self.mat = [[None] * w for _ in range(h)]
        self.over = {}

    def _set(self, x, y, v, mat, mode):
        if not (0 <= x < self.w and 0 <= y < self.h):
            return
        row = self.hg[y]
        if mode == "max":
            if v > row[x] or self.mat[y][x] is None:
                row[x] = v
                if mat:
                    self.mat[y][x] = mat
        elif mode == "add":
            row[x] += v
            if mat and v > 0.3:
                self.mat[y][x] = mat
        elif mode == "sub":
            row[x] -= v

    def dome(self, cx, cy, rx, ry, h, mat=None, mode="max", lift=0.0, power=0.5):
        """An ellipsoid lump. power 0.5: round; lower is flatter-topped."""
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                u, v = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
                q = u * u + v * v
                if q < 1.0:
                    self._set(x, y, lift + (1.0 - q) ** power * h, mat, mode)

    def stroke(self, pts, width, h, mat=None, mode="add", taper=True):
        """A line of round lumps (or with mode "sub", a groove)."""
        n = len(pts) - 1
        for i in range(n):
            (x0, y0), (x1, y1) = pts[i], pts[i + 1]
            steps = max(1, int(math.hypot(x1 - x0, y1 - y0) * 2))
            for k in range(steps + 1):
                t = k / steps
                f = (i + t) / n
                w = width * (0.6 + 0.4 * math.sin(math.pi * f)) if taper else width
                cx, cy = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
                for y in range(int(cy - w) - 1, int(cy + w) + 2):
                    for x in range(int(cx - w) - 1, int(cx + w) + 2):
                        d = math.hypot(x + 0.5 - cx, y + 0.5 - cy) / w
                        if d < 1.0:
                            v = (1.0 - d * d) * h / (steps * 0.35 + 1.0) if mode != "max" else (1.0 - d * d) * h
                            self._set(x, y, v, mat, mode)

    def poly(self, pts, h, mat, edge=4.0, mode="max", lift=0.0, xprof=None):
        """A flat-topped shape rolling off over `edge` px at its rim.
        xprof(x) -> 0..1 scales the height across x (a cylinder)."""
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        x0, x1 = int(min(xs)) - 1, int(max(xs)) + 2
        y0, y1 = int(min(ys)) - 1, int(max(ys)) + 2
        for y in range(max(0, y0), min(self.h, y1)):
            for x in range(max(0, x0), min(self.w, x1)):
                px, py = x + 0.5, y + 0.5
                if not _inside(px, py, pts):
                    continue
                d = _edge_dist(px, py, pts)
                k = math.sqrt(min(1.0, d / edge))
                v = lift + h * k * (xprof(x) if xprof else 1.0)
                self._set(x, y, v, mat, mode)

    def blur(self, r, x0=0, y0=0, x1=None, y1=None):
        """Soften the relief in a box (removes steps between lumps)."""
        x1 = self.w if x1 is None else x1
        y1 = self.h if y1 is None else y1
        src = [row[:] for row in self.hg]
        tmp = [row[:] for row in src]
        for y in range(y0, y1):
            for x in range(x0, x1):
                s, n = 0.0, 0
                for dx in range(-r, r + 1):
                    xx = x + dx
                    if 0 <= xx < self.w and self.mat[y][xx] is not None:
                        s += src[y][xx]
                        n += 1
                tmp[y][x] = s / n if n else src[y][x]
        for y in range(y0, y1):
            for x in range(x0, x1):
                if self.mat[y][x] is None:
                    continue
                s, n = 0.0, 0
                for dy in range(-r, r + 1):
                    yy = y + dy
                    if 0 <= yy < self.h and self.mat[yy][x] is not None:
                        s += tmp[yy][x]
                        n += 1
                self.hg[y][x] = s / n if n else tmp[y][x]

    def paint(self, x, y, col):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.over[(int(x), int(y))] = col

    def material(self, x0, y0, x1, y1, mat, test=None):
        for y in range(y0, y1):
            for x in range(x0, x1):
                if 0 <= x < self.w and 0 <= y < self.h and self.mat[y][x] is not None \
                        and (test is None or test(x, y)):
                    self.mat[y][x] = mat


def _inside(px, py, pts):
    c = False
    n = len(pts)
    for i in range(n):
        (xa, ya), (xb, yb) = pts[i], pts[(i + 1) % n]
        if (ya > py) != (yb > py) and px < (xb - xa) * (py - ya) / (yb - ya) + xa:
            c = not c
    return c


def _edge_dist(px, py, pts):
    best = 1e9
    n = len(pts)
    for i in range(n):
        (xa, ya), (xb, yb) = pts[i], pts[(i + 1) % n]
        dx, dy = xb - xa, yb - ya
        ln2 = dx * dx + dy * dy or 1.0
        t = max(0.0, min(1.0, ((px - xa) * dx + (py - ya) * dy) / ln2))
        best = min(best, math.hypot(px - (xa + dx * t), py - (ya + dy * t)))
    return best


# ------------------------------------------------------------------ output
def write(rel, name, strength=0.9):
    """Albedo from material + cavity, normals from the relief, specular."""
    W, H = rel.w, rel.h
    # Cavity: height against a local average. Creases dark, ridges light.
    avg = Relief(W, H)
    avg.hg = [row[:] for row in rel.hg]
    avg.mat = rel.mat
    avg.blur(4)
    rows, nrows, srows = [], [], []
    for y in range(H):
        r, nr, sr = [], [], []
        for x in range(W):
            m = rel.mat[y][x]
            if m is None:
                r += [0, 0, 0, 0]
                nr += [128, 128, 255, 0]
                sr += [0, 0, 0, 0]
                continue
            mat = MATS[m]
            cav = rel.hg[y][x] - avg.hg[y][x]
            tone = 0 if cav < -0.8 else (2 if cav > 0.8 else 1)
            col = rel.over.get((x, y), mat.tones[tone])
            r += [col[0], col[1], col[2], 255]

            def hs(dx, dy):
                xx, yy = x + dx, y + dy
                if 0 <= xx < W and 0 <= yy < H and rel.mat[yy][xx] is not None:
                    return rel.hg[yy][xx]
                return rel.hg[y][x]

            nx = -(hs(1, 0) - hs(-1, 0)) * 0.5 * strength
            ny = (hs(0, 1) - hs(0, -1)) * 0.5 * strength
            ln = math.sqrt(nx * nx + ny * ny + 1.0)
            nr += [int((nx / ln * 0.5 + 0.5) * 255), int((ny / ln * 0.5 + 0.5) * 255),
                   int((1.0 / ln * 0.5 + 0.5) * 255), 255]
            sv = int(mat.spec * 255)
            sr += [sv, sv, sv, int(mat.shine * 255)]
        rows.append(r)
        nrows.append(nr)
        srows.append(sr)
    base = os.path.join(ART, "closeup", name)
    os.makedirs(os.path.dirname(base), exist_ok=True)
    _write_png(base + ".png", W, H, rows)
    _write_png(base + "_n.png", W, H, nrows)
    _write_png(base + "_s.png", W, H, srows)
    res = "res://art/closeup/" + name
    with open(base + ".tres", "w") as f:
        f.write('[gd_resource type="CanvasTexture" load_steps=4 format=3]\n\n'
                '[ext_resource type="Texture2D" path="%s.png" id="1_diffuse"]\n'
                '[ext_resource type="Texture2D" path="%s_n.png" id="2_normal"]\n'
                '[ext_resource type="Texture2D" path="%s_s.png" id="3_specular"]\n\n'
                '[resource]\ndiffuse_texture = ExtResource("1_diffuse")\n'
                'normal_texture = ExtResource("2_normal")\n'
                'specular_texture = ExtResource("3_specular")\n' % (res, res, res))
    print("wrote art/closeup/%s %dx%d" % (name, W, H))


# ------------------------------------------------------------------ marsh
def marsh():
    """Commander Marsh, head and shoulders, looking straight at you. 200x232.
    Under the peak of his cap his eyes are in shadow until the light finds
    them. A thin hard mouth, deep lines from the nose, a pale scar through
    his right eyebrow, grey at the temples, the collar of the greatcoat up.
    The only colour is the cap's red band."""
    W, H = 200, 232
    R = Relief(W, H)
    cx = 100
    # Shoulders and the greatcoat.
    R.poly([(0, H), (0, 196), (30, 182), (70, 174), (130, 174), (170, 182), (W, 196), (W, H)], 16.0, "coat",
           edge=10.0, xprof=lambda x: 0.55 + 0.45 * math.cos((x - cx) / 130.0))
    for sx in (1, -1):
        # Epaulettes, buttoned at the collar end.
        ex = cx + sx * 66
        R.poly([(ex - 18, 186), (ex + 18, 184), (ex + 18, 193), (ex - 18, 195)], 3.0, "coat", edge=2.0,
               mode="add")
        R.dome(cx + sx * 50, 189, 2.6, 2.6, 2.5, "metal", mode="add")
        # The collar, turned up round his neck.
        R.poly([(cx + sx * 20, 150), (cx + sx * 38, 158), (cx + sx * 46, 198), (cx + sx * 30, 216),
                (cx + sx * 14, 198)], 24.0, "coat", edge=6.0)
    # The shirt and tie in the V of the collar.
    R.poly([(cx - 17, 172), (cx + 17, 172), (cx + 6, H), (cx - 6, H)], 14.0, "shirt", edge=3.0)
    R.poly([(cx - 4, 184), (cx + 4, 184), (cx + 5, H), (cx - 5, H)], 16.0, "shirt", edge=2.0)
    R.dome(cx, 184, 5, 4, 18.5, "shirt")                            # the tie knot
    R.dome(cx - 22, 224, 3, 3, 21, "metal")                         # coat buttons
    R.dome(cx + 22, 224, 3, 3, 21, "metal")
    # The neck: a column, the Adam's apple.
    R.poly([(cx - 21, 148), (cx + 21, 148), (cx + 19, 180), (cx - 19, 180)], 22.0, "skin", edge=3.0,
           xprof=lambda x: max(0.0, 1.0 - ((x - cx) / 23.0) ** 2) ** 0.5)
    R.dome(cx, 168, 4, 5, 2.0, "skin", mode="add", power=1.2)
    # Ears, behind the line of the face.
    for sx in (1, -1):
        R.dome(cx + sx * 41, 110, 5, 12, 20.0, "skin")
        R.dome(cx + sx * 41, 111, 2.5, 7, 1.6, mode="sub", power=1.2)
    # The head: an egg, broad and square at the jaw.
    R.dome(cx, 108, 40, 54, 34.0, "skin")
    R.dome(cx, 136, 35, 26, 31.0, "skin", power=0.4)
    for sx in (1, -1):
        R.dome(cx + sx * 35, 96, 8, 12, 2.5, mode="sub", power=1.5)   # temples
    R.blur(2, 50, 60, 150, 170)
    # The brow ridge, and the frown between the brows.
    R.dome(cx, 94, 32, 6, 3.5, "skin", mode="add", power=1.5)
    R.stroke([(cx - 3, 88), (cx - 2, 96)], 1.0, 1.0, mode="sub", taper=False)
    R.stroke([(cx + 3, 88), (cx + 2, 96)], 1.0, 1.0, mode="sub", taper=False)
    # Sockets, eyes narrowed under heavy lids, the bags under them.
    for sx in (1, -1):
        ex = cx + sx * 17
        R.dome(ex, 103, 10, 6, 4.5, mode="sub", power=1.2)
        R.dome(ex, 104, 6, 2.6, 2.6, "eye", mode="add", power=0.8)
        R.dome(ex, 101.6, 8, 2.4, 2.2, "skin", mode="add", power=1.2)
        R.dome(ex, 107.5, 7, 1.6, 1.0, "skin", mode="add", power=1.5)
        R.stroke([(ex + sx * 9, 102), (ex + sx * 13, 100)], 0.8, 0.7, mode="sub", taper=False)
        R.stroke([(ex + sx * 9, 106), (ex + sx * 13, 107)], 0.8, 0.7, mode="sub", taper=False)
    # The nose: a straight bridge, the tip, the wings.
    for i in range(14):
        t = i / 13.0
        y = int(96 + t * 27)
        R.dome(cx, y, 2.4 + t * 2.6, 3.0, 2.6 + t * 4.0, "skin", mode="max", lift=R.hg[y][cx] - 0.8, power=0.8)
    R.dome(cx, 124, 6, 4.5, 4.0, "skin", mode="add", power=1.0)
    R.dome(cx - 6, 127, 3.5, 2.6, 2.0, "skin", mode="add", power=1.2)
    R.dome(cx + 6, 127, 3.5, 2.6, 2.0, "skin", mode="add", power=1.2)
    # Cheekbones, the hollows under them, the hard lines from the nose.
    for sx in (1, -1):
        R.dome(cx + sx * 26, 116, 14, 8, 2.2, "skin", mode="add", power=2.0)
        R.dome(cx + sx * 23, 136, 10, 12, 2.2, mode="sub", power=1.5)
        R.stroke([(cx + sx * 7, 129), (cx + sx * 12, 137), (cx + sx * 15, 147)], 1.8, 1.8, mode="sub")
    # The mouth: thin lips pressed together, the corners turned down.
    R.dome(cx, 140.5, 11, 1.8, 0.8, "lip", mode="add", power=1.2)
    R.dome(cx, 144.2, 9, 2.2, 1.2, "lip", mode="add", power=1.2)
    R.stroke([(cx - 12, 143.8), (cx - 6, 142.4), (cx + 6, 142.4), (cx + 12, 143.8)], 1.1, 2.2, mode="sub",
             taper=False)
    # The chin, a square jaw line.
    R.dome(cx, 155, 14, 7, 2.5, "skin", mode="add", power=1.5)
    R.blur(1, 56, 86, 144, 166)
    # The scar: through his right eyebrow (your left), pale and raised.
    R.stroke([(cx - 26, 86), (cx - 23, 96), (cx - 21, 104)], 0.9, 1.0, "scar", mode="add", taper=False)
    # Brows: grey, heavy, drawn down in the middle.
    for sx in (1, -1):
        pts = [(cx + sx * 6, 97), (cx + sx * 15, 95), (cx + sx * 26, 95)]
        R.stroke(pts, 1.6, 1.2, "brow", mode="add")
    # Grey hair at the temples, under the cap.
    for sx in (1, -1):
        x0 = cx + sx * 38
        R.poly([(x0 - 6, 70), (x0 + 6, 70), (x0 + 6, 104), (x0 - 2 * sx, 102)], 2.0, "hair",
               edge=1.5, mode="add")
        for i in range(5):
            R.stroke([(x0 - 4 + i * 2, 72), (x0 - 5 + i * 2, 100)], 0.6, 0.5, mode="sub", taper=False)
    # The cap: crown tipped up at the front, the red band, the badge, the
    # black peak shading his eyes.
    def cyl(r):
        return lambda x: max(0.0, 1.0 - ((x - cx) / r) ** 2) ** 0.5
    R.poly([(46, 66), (154, 66), (176, 38), (162, 22), (cx, 12), (38, 22), (24, 38)], 18.0, "cap",
           edge=10.0, lift=30.0, xprof=cyl(92), mode="max")
    R.poly([(52, 62), (148, 62), (150, 79), (50, 79)], 10.0, "band", edge=2.0, lift=34.0,
           xprof=cyl(60), mode="max")
    R.dome(cx, 46, 8, 7, 3.5, "metal", mode="add")
    R.poly([(46, 78), (154, 78), (162, 84), (138, 93), (cx, 96), (62, 93), (38, 84)], 8.0, "peak",
           edge=4.0, lift=44.0, mode="max")
    # Hand-placed pixels: the eyes looking straight at you, the nostrils, the
    # badge's wreath, the band's piping.
    for sx in (1, -1):
        ex = cx + sx * 17
        for dx in (-1, 0):
            for dy in (-1, 0):
                R.paint(ex + dx, 104 + dy, (58, 64, 66))      # grey eyes
        R.paint(ex - 1 if sx > 0 else ex, 104, (12, 12, 13))  # pupils
        R.paint(ex - 1 if sx > 0 else ex, 103, (12, 12, 13))
        R.paint(cx + sx * 5 - (1 if sx < 0 else 0), 128, (24, 12, 12))   # nostrils
        R.paint(cx + sx * 4 - (1 if sx < 0 else 0), 128, (40, 22, 20))
    for i, (dx, dy) in enumerate([(-5, 2), (-4, 4), (-2, 5), (2, 5), (4, 4), (5, 2)]):
        R.paint(cx + dx, 46 + dy, (150, 142, 116))
    R.paint(cx, 44, (190, 182, 156))
    for x in range(52, 149):
        R.paint(x, 62, P.RED[2])                                     # the band's piping
    write(R, "marsh")


# ------------------------------------------------------------- the drawing
def drawing():
    """Jamie's drawing, held up to you: the three of you in wax crayon on a
    sheet that's been folded in half. Mum in her work uniform (a tunic and a
    lanyard), you, and him in his yellow hoodie, holding hands (your hand is
    massive: "hands are hard"). A sun, though it's night, and a red heart:
    the one colour the post FX lets through. His thumbs hold the bottom
    corners, his cuffs hanging past them. 196x140."""
    import random
    W, H = 196, 140
    R = Relief(W, H)
    rng = random.Random(1409)
    # The sheet: ragged at the edges, a fold across the middle, a soft curl.
    for y in range(H):
        for x in range(W):
            edge = min(x, y, W - 1 - x, H - 1 - y)
            if edge < 2 and rng.random() < (0.55 if edge == 0 else 0.2):
                continue
            curl = 0.6 * (abs(x - W / 2) / (W / 2)) ** 2
            fold = -0.9 * max(0.0, 1.0 - abs(y - 70) / 2.5)
            R._set(x, y, curl + fold, "paper", "max")
            R.hg[y][x] = curl + fold

    def crayon(pts, mat, width=1.2, gaps=0.16):
        """A wax line: wobbly, a pixel or two wide, the paper's tooth showing."""
        for i in range(len(pts) - 1):
            (x0, y0), (x1, y1) = pts[i], pts[i + 1]
            n = max(1, int(math.hypot(x1 - x0, y1 - y0) * 2))
            for k in range(n + 1):
                t = k / n
                cx = x0 + (x1 - x0) * t + rng.uniform(-0.35, 0.35)
                cy = y0 + (y1 - y0) * t + rng.uniform(-0.35, 0.35)
                for y in range(int(cy - width), int(cy + width) + 1):
                    for x in range(int(cx - width), int(cx + width) + 1):
                        if math.hypot(x + 0.5 - cx, y + 0.5 - cy) <= width and rng.random() > gaps \
                                and R.mat[y][x] is not None if 0 <= x < W and 0 <= y < H else False:
                            R._set(x, y, R.hg[y][x] + 0.5, mat, "max")

    def ring(cx, cy, r, mat, width=1.1):
        pts = [(cx + math.cos(a / 18 * math.tau) * r, cy + math.sin(a / 18 * math.tau) * r) for a in range(19)]
        crayon(pts, mat, width)

    def hatch(pts, mat, gap=3, slope=1):
        """Filled the way a nine-year-old fills: diagonal scribbles, gaps."""
        xs, ys = [p[0] for p in pts], [p[1] for p in pts]
        for y in range(int(min(ys)), int(max(ys)) + 1):
            for x in range(int(min(xs)), int(max(xs)) + 1):
                if _inside(x + 0.5, y + 0.5, pts) and (x + slope * y + rng.randint(0, 1)) % gap == 0 \
                        and rng.random() > 0.12 and R.mat[y][x] is not None:
                    R._set(x, y, R.hg[y][x] + 0.4, mat, "max")

    # The sun (it's night; he doesn't care).
    hatch([(17, 15), (35, 15), (35, 33), (17, 33)], "cr_yellow", 2)
    ring(26, 24, 9, "cr_yellow")
    for a in range(8):
        ang = a / 8 * math.tau + 0.2
        crayon([(26 + math.cos(ang) * 12, 24 + math.sin(ang) * 12),
                (26 + math.cos(ang) * 18, 24 + math.sin(ang) * 18)], "cr_yellow", 0.9)
    # A red heart over the three of you.
    heart = [(98 + 7.5 * (16 * math.sin(t) ** 3) / 16, 22 - 7.5 * (13 * math.cos(t) - 5 * math.cos(2 * t)
             - 2 * math.cos(3 * t) - math.cos(4 * t)) / 16) for t in [i / 24 * math.tau for i in range(25)]]
    hatch(heart, "cr_red", 2, -1)
    crayon(heart, "cr_red", 1.0)
    # The ground: a green scribble.
    g = [(6 + i * 4, 119 + (2 if i % 2 else -1) + rng.uniform(-1, 1)) for i in range(47)]
    crayon(g, "cr_green", 1.0)
    crayon([(p[0] + 2, p[1] + 3) for p in g[3:-3]], "cr_green", 0.8, 0.4)

    def person(cx, head_y, head_r, body, colour, legs_to=117, hair=None):
        ring(cx, head_y, head_r, "cr_peach")
        R.paint(int(cx - head_r * 0.4), int(head_y - 1), (36, 36, 40))           # dot eyes
        R.paint(int(cx + head_r * 0.4), int(head_y - 1), (36, 36, 40))
        crayon([(cx - head_r * 0.4, head_y + head_r * 0.35), (cx, head_y + head_r * 0.55),
                (cx + head_r * 0.4, head_y + head_r * 0.35)], "cr_black", 0.6, 0.0)  # a smile
        if hair:
            crayon(hair, "cr_brown", 1.1)
        hatch(body, colour, 3)
        crayon(body + [body[0]], colour, 1.0)
        bottom = max(p[1] for p in body)
        crayon([(cx - 4, bottom), (cx - 5, legs_to)], "cr_black", 1.0)
        crayon([(cx + 4, bottom), (cx + 5, legs_to)], "cr_black", 1.0)

    # Mum, in her work uniform: a tunic, a lanyard and its badge.
    person(50, 50, 8, [(42, 61), (58, 61), (65, 100), (35, 100)], "cr_blue",
           hair=[(41, 52), (42, 44), (50, 40), (58, 44), (59, 52), (60, 60)])
    crayon([(46, 61), (50, 72), (54, 61)], "cr_black", 0.7, 0.05)
    hatch([(48, 72), (53, 72), (53, 78), (48, 78)], "paper", 9)
    crayon([(48, 72), (53, 72), (53, 78), (48, 78), (48, 72)], "cr_black", 0.7, 0.0)
    crayon([(42, 66), (30, 84)], "cr_peach", 1.0)
    crayon([(58, 66), (74, 78)], "cr_peach", 1.0)
    # You: a dark jacket, messy hair, your arm out to him.
    person(98, 57, 7, [(89, 66), (107, 66), (108, 99), (88, 99)], "cr_grey",
           hair=[(90, 56), (91, 49), (98, 46), (106, 49), (107, 56), (104, 50), (99, 48)])
    crayon([(89, 70), (78, 80)], "cr_peach", 1.0)
    crayon([(107, 70), (118, 84)], "cr_peach", 1.0)
    # Him: small, the yellow hoodie, hood up.
    person(140, 76, 6, [(132, 84), (148, 84), (150, 104), (130, 104)], "cr_yellow")
    crayon([(133, 76), (134, 69), (140, 66), (146, 69), (147, 76)], "cr_yellow", 1.3)
    crayon([(132, 88), (124, 86)], "cr_peach", 1.0)
    # Your hands, joined: one massive hand.
    hatch([(116, 80), (126, 80), (126, 91), (116, 91)], "cr_peach", 2)
    ring(121, 85.5, 5.5, "cr_peach", 1.0)
    # His thumbs on the bottom corners, the hoodie cuffs past them.
    for cx in (12, 184):
        R.dome(cx, 136, 6, 7, 2.4, "kid_skin", power=0.6)
        R.dome(cx + (4 if cx < 98 else -4), 133, 3.2, 4.5, 2.8, "kid_skin", power=0.6)
        R.dome(cx, 142, 12, 6, 3.4, "hood", power=0.5)
        for x in range(cx - 11, cx + 12, 3):
            for y in range(137, 140):
                R._set(x, y, R.hg[y][x] - 0.6 if 0 <= x < W else 0.0, None, "add")
    write(R, "drawing", strength=0.8)


def build():
    marsh()
    drawing()
