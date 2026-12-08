#!/usr/bin/env python3
"""Builds the Phase 1 test area, Hazel Road, as Godot scenes:

    python3 tools/build_area.py

  areas/hazel_road/hazel_road.tscn   the area root: darkness, skies, spawns,
                                     camera zones, the chunk streamer
  areas/hazel_road/chunk_N.tscn      768 px strips (all three lanes), streamed

The layout is a table in this file (TERRACE, STREET_LIGHTS, ...), with every
number in world pixels, so the street, the gardens and the inside of No. 14
line up with the art (the house numbers come from tools/art/street.py and
house14.json). Re-running it overwrites the scenes. Once we start dressing an
area by hand in the editor, stop running it for that area.

Lanes (scripts/core/lanes.gd): street floor y=0, gardens y=-1000, inside y=-2000.
"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "areas", "hazel_road")

CHUNK_W = 768
CHUNKS = 4
STREET_Y, GARDEN_Y, INSIDE_Y = 0, -1000, -2000
WORLD_W = CHUNK_W * CHUNKS
GARDEN_X0, GARDEN_X1 = 280, 1960

# The terrace: (house number, art, x). Facades are 224 wide; the ginnel (an
# alley through to the backs) is the gap between 6 and 8.
TERRACE = [(2, "facade_h", -148), (4, "facade_i", 76), (6, "facade_d", 300), (8, "facade_e", 588),
           (10, "facade_a", 812), (12, "facade_b", 1036), (14, "facade_c", 1260), (16, "facade_f", 1484),
           (18, "facade_g", 1708), (20, "facade_j", 1932), (22, "facade_k", 2156), (24, "facade_l", 2380),
           (26, "facade_m", 2604)]
# The gardens behind these (the rest are walled off).
GARDEN_HOUSES = [6, 8, 10, 12, 14, 16, 18]
GINNEL = (524, 588)
HOME = 1260                          # No. 14: Mae and Jamie's
FACADE_H = 216
# street.py facade(): the door is x 24..46, the recess 18..52
DOOR_X = 35

STREET_LIGHTS = [(150, True, False), (700, True, False), (1180, True, True), (1660, True, False),
                 (2150, False, False), (2700, True, False)]
CARS = [("car_hatch", 880), ("car_saloon", 1560), ("car_hatch", 2320)]
DOORWAYS = [8, 10, 12, 16]           # recesses you can press into
PICKUPS = [("bottle", 250, STREET_Y), ("bottle", 1150, STREET_Y), ("brick", 700, GARDEN_Y),
           ("bottle", 1580, GARDEN_Y)]
ZOMBIES = [("pryce", 1450, STREET_Y, 110.0)]

# Gardens: fences you vault, the wall you can't (go via the shed roof).
FENCES = [812, 1260, 1484, 1708]
WALL_X = 1036
SHED_X = 944                         # 80 wide; the roof is a one-way platform
GARDEN_BINS_X = 1062                 # a step back up onto the wall from No. 12's side
# No streetlights back here: a thin cold moonlight so the gardens read at all
# (stealth strength low: moonlight barely helps them see you).
MOON_X = [420, 820, 1220, 1620]


class Scene:
    def __init__(self):
        self.ext = []
        self.sub = []
        self.nodes = []
        self._ids = {}

    def res(self, kind, path):
        key = (kind, path)
        if key not in self._ids:
            self._ids[key] = "%d_%s" % (len(self._ids) + 1, os.path.basename(path).split(".")[0])
            self.ext.append('[ext_resource type="%s" path="%s" id="%s"]' % (kind, path, self._ids[key]))
        return 'ExtResource("%s")' % self._ids[key]

    def subres(self, kind, props):
        sid = "s%d" % (len(self.sub) + 1)
        body = "".join("%s = %s\n" % kv for kv in props)
        self.sub.append('[sub_resource type="%s" id="%s"]\n%s' % (kind, sid, body))
        return 'SubResource("%s")' % sid

    def node(self, name, kind, parent=".", props=(), instance=None):
        head = '[node name="%s"' % name
        if kind:
            head += ' type="%s"' % kind
        head += ' parent="%s"' % parent
        if instance:
            head += " instance=%s" % instance
        head += "]"
        self.nodes.append(head + "\n" + "".join("%s = %s\n" % kv for kv in props))

    def write(self, path):
        steps = len(self.ext) + len(self.sub) + 1
        parts = ["[gd_scene load_steps=%d format=3]\n" % steps, "\n".join(self.ext) + "\n"]
        if self.sub:
            parts.append("\n".join(self.sub))
        parts.append("\n".join(self.nodes))
        with open(path, "w") as f:
            f.write("\n".join(parts))
        print("wrote", os.path.relpath(path, ROOT))


def v(x, y):
    return "Vector2(%g, %g)" % (x, y)


def col(r, g, b, a=1.0):
    return "Color(%g, %g, %g, %g)" % (r, g, b, a)


UNSHADED = None


def unshaded(sc):
    return sc.subres("CanvasItemMaterial", [("light_mode", "1")])


def sprite(sc, name, tex, x, y, parent=".", z=0, region=None):
    props = [("position", v(x, y)), ("texture", sc.res("Texture2D", "res://art/" + tex + ".tres")),
             ("centered", "false")]
    if z:
        props.append(("z_index", str(z)))
    if region:
        props += [("texture_repeat", "2"), ("region_enabled", "true"),
                  ("region_rect", "Rect2(0, 0, %d, %d)" % region)]
    sc.node(name, "Sprite2D", parent, props)


def solid(sc, name, x, y, w, h, one_way=False, occlude=False):
    props = [("position", v(x, y)), ("script", sc.res("Script", "res://scenes/world/solid_block.gd")),
             ("size", v(w, h))]
    if one_way:
        props.append(("one_way", "true"))
    if occlude:
        props.append(("occlude", "true"))
    sc.node(name, "StaticBody2D", ".", props)


def scripted(sc, name, kind, script, x, y, props=()):
    sc.node(name, kind, ".", [("position", v(x, y)), ("script", sc.res("Script", script))] + list(props))


def q(s):
    return '"%s"' % s


# --------------------------------------------------------------------- chunks

def in_chunk(x, i):
    return CHUNK_W * i <= max(x, 0) < CHUNK_W * (i + 1)


def build_chunk(i):
    sc = Scene()
    sc.node("chunk_%d" % i, "Node2D", None)
    sc.nodes[0] = sc.nodes[0].replace(' parent="None"', "")
    x0, x1 = CHUNK_W * i, CHUNK_W * (i + 1)

    # ---- street lane
    sprite(sc, "StreetGround", "street/ground", x0, STREET_Y - 8, region=(CHUNK_W, 96))
    solid(sc, "StreetFloor", x0, STREET_Y, CHUNK_W, 64)
    if i == 0:
        solid(sc, "StreetEndL", -16, -400, 16, 464)
    if i == CHUNKS - 1:
        solid(sc, "StreetEndR", WORLD_W - 180, -400, 16, 464)
    for num, art, x in TERRACE:
        if not in_chunk(x, i):
            continue
        sprite(sc, "No%d" % num, "street/" + art, x, STREET_Y - 8 - FACADE_H)
        door = x + DOOR_X
        if num in DOORWAYS:
            scripted(sc, "Doorway%d" % num, "Area2D", "res://scenes/world/hiding_spot.gd", door, STREET_Y,
                     [("kind", q("doorway")), ("hide_offset", v(0, -2)), ("hidden_z", "0")])
        if num == 12:
            scripted(sc, "Door12", "Area2D", "res://scenes/world/lane_door.gd", door, STREET_Y,
                     [("locked", "true"), ("locked_line", q("ch01_jamie:boarded")), ("sound", q("knock"))])
        if num == 14:
            scripted(sc, "Door14", "Area2D", "res://scenes/world/lane_door.gd", door, STREET_Y,
                     [("pair_id", q("front14"))])
            # The coal hatch in the pavement, and what she says about it.
            sc.node("CoalHatch", "ColorRect", ".", [("offset_left", str(x + 64)), ("offset_top", str(STREET_Y - 3)),
                                                     ("offset_right", str(x + 77)), ("offset_bottom", str(STREET_Y - 1)),
                                                     ("color", col(0.03, 0.03, 0.035))])
            scripted(sc, "Hatch14", "Area2D", "res://scenes/world/lane_door.gd", x + 70, STREET_Y,
                     [("pair_id", q("grate14")), ("sound", q("clunk")), ("crouch_through", "true"),
                      ("reach", v(18, 30))])
            scripted(sc, "SayGrate", "Area2D", "res://scenes/world/story_trigger.gd", x + 70, STREET_Y,
                     [("sequence", q("grate")), ("reach", v(30, 40))])
            # Home: the TV on downstairs, Jamie's candle upstairs.
            scripted(sc, "Win14TV", "Node2D", "res://scenes/world/window_light.gd", x + 68, STREET_Y - 8 - FACADE_H + 153,
                     [("size", v(74, 44)), ("kind", q("tv")), ("glow", "0.22")])
            scripted(sc, "Win14Jamie", "Node2D", "res://scenes/world/window_light.gd", x + 80, STREET_Y - 8 - FACADE_H + 70,
                     [("size", v(48, 46)), ("kind", q("candle")), ("glow", "0.26")])
            scripted(sc, "SayZombie", "Area2D", "res://scenes/world/story_trigger.gd", 1000, STREET_Y,
                     [("sequence", q("first_zombie")), ("reach", v(30, 80))])
        if num == 16:
            scripted(sc, "Win16", "Node2D", "res://scenes/world/window_light.gd", x + 22, STREET_Y - 8 - FACADE_H + 76,
                     [("size", v(26, 36)), ("kind", q("warm")), ("glow", "0.2"), ("spill", "0.4")])
    if in_chunk(GINNEL[0], i):
        gx = (GINNEL[0] + GINNEL[1]) // 2
        sc.node("GinnelDark", "ColorRect", ".", [("offset_left", str(GINNEL[0])), ("offset_top", str(STREET_Y - 8 - 150)),
                                                 ("offset_right", str(GINNEL[1])), ("offset_bottom", str(STREET_Y - 8)),
                                                 ("color", col(0.015, 0.015, 0.02))])
        sprite(sc, "GinnelLintel", "garden/wall", GINNEL[0], STREET_Y - 8 - FACADE_H, region=(64, 66))
        scripted(sc, "Ginnel", "Area2D", "res://scenes/world/lane_door.gd", gx, STREET_Y,
                 [("pair_id", q("ginnel")), ("sound", q("creak")), ("reach", v(40, 40))])
        scripted(sc, "SayGinnel", "Area2D", "res://scenes/world/story_trigger.gd", gx, STREET_Y,
                 [("sequence", q("ginnel")), ("reach", v(80, 60))])
    for x, on, dying in STREET_LIGHTS:
        if in_chunk(x, i):
            props = [] if on else [("on", "false")]
            if dying:
                props.append(("dying", "true"))
            scripted(sc, "Lamp%d" % x, "Node2D", "res://scenes/world/street_light.gd", x, STREET_Y - 4, props)
    for art, x in CARS:
        if not in_chunk(x, i):
            continue
        w = 88 if art == "car_hatch" else 102
        sprite(sc, "Car%d" % x, "street/" + art, x - w // 2, 44 - 38, z=1)
        occ = sc.subres("OccluderPolygon2D", [("polygon", "PackedVector2Array(%d, %d, %d, %d, %d, %d, %d, %d)" % (
            x - w // 2 + 6, 22, x + w // 2 - 6, 22, x + w // 2 - 4, 40, x - w // 2 + 4, 40))])
        sc.node("CarShadow%d" % x, "LightOccluder2D", ".", [("occluder", occ)])
        scripted(sc, "BehindCar%d" % x, "Area2D", "res://scenes/world/hiding_spot.gd", x, STREET_Y,
                 [("kind", q("car")), ("hide_offset", v(-8, 36)), ("hidden_z", "0"), ("reach", v(w - 24, 36))])
    if in_chunk(230, i):
        sprite(sc, "Bins", "street/bins", 214, STREET_Y - 8 - 24 + 4)
    if in_chunk(40, i):
        sprite(sc, "BarrierW", "street/barrier", -20, 50 - 64, z=1)
    if in_chunk(2860, i):
        sprite(sc, "BarrierE", "street/barrier", 2800, 50 - 64, z=1)
    if in_chunk(2200, i):
        scripted(sc, "SayMegaphone", "Area2D", "res://scenes/world/story_trigger.gd", 2200, STREET_Y,
                 [("sequence", q("megaphone_again")), ("reach", v(40, 80))])

    # ---- garden lane
    gx0, gx1 = max(x0, GARDEN_X0), min(x1, GARDEN_X1)
    if gx0 < gx1:
        sprite(sc, "GardenGround", "garden/ground", gx0, GARDEN_Y - 4, region=(gx1 - gx0, 48))
        solid(sc, "GardenFloor", gx0, GARDEN_Y, gx1 - gx0, 64)
    if in_chunk(GARDEN_X0, i):
        solid(sc, "GardenEndL", GARDEN_X0 - 16, GARDEN_Y - 400, 16, 464)
        sprite(sc, "GardenWallL", "garden/wall", GARDEN_X0 - 20, GARDEN_Y - 4 - 84)
    if in_chunk(GARDEN_X1 - 1, i):
        solid(sc, "GardenEndR", GARDEN_X1, GARDEN_Y - 400, 16, 464)
        sprite(sc, "GardenWallR", "garden/wall", GARDEN_X1, GARDEN_Y - 4 - 84)
    for k, (num, _art, x) in enumerate(TERRACE):
        if num not in GARDEN_HOUSES or not in_chunk(x, i):
            continue
        sprite(sc, "Back%d" % num, "garden/rear_" + ("a" if k % 2 == 0 else "b"), x, GARDEN_Y - 4 - FACADE_H)
        if num == 14:
            scripted(sc, "BackDoor14", "Area2D", "res://scenes/world/lane_door.gd", x + 201, GARDEN_Y,
                     [("pair_id", q("back14"))])
        if num == 16:
            scripted(sc, "Win16Back", "Node2D", "res://scenes/world/window_light.gd", x + 162, GARDEN_Y - 4 - FACADE_H + 156,
                     [("size", v(24, 30)), ("kind", q("warm")), ("glow", "0.18"), ("spill", "0.35")])
    if in_chunk(GINNEL[0], i):
        gx = (GINNEL[0] + GINNEL[1]) // 2
        sprite(sc, "GinnelGate", "garden/gate", gx - 20, GARDEN_Y - 4 - 64 + 2)
        scripted(sc, "GinnelBack", "Area2D", "res://scenes/world/lane_door.gd", gx, GARDEN_Y,
                 [("pair_id", q("ginnel")), ("sound", q("creak")), ("reach", v(40, 40))])
    for x in FENCES:
        if not in_chunk(x, i):
            continue
        sprite(sc, "Fence%d" % x, "garden/fence", x - 12, GARDEN_Y - 4 - 56 + 4)
        solid(sc, "FenceBlock%d" % x, x - 3, GARDEN_Y - 50, 6, 50)
        scripted(sc, "FenceVault%d" % x, "Area2D", "res://scenes/world/ledge.gd", x, GARDEN_Y,
                 [("kind", q("vault")), ("top", v(0, -52)), ("land_distance", "16.0"), ("reach", v(48, 40))])
    if in_chunk(WALL_X, i):
        sprite(sc, "Wall", "garden/wall", WALL_X, GARDEN_Y - 4 - 84 + 4)
        solid(sc, "WallBlock", WALL_X, GARDEN_Y - 84, 20, 84)
        scripted(sc, "WallTop", "Area2D", "res://scenes/world/ledge.gd", WALL_X + 10, GARDEN_Y - 52,
                 [("kind", q("mantle")), ("top", v(0, -32)), ("reach", v(64, 48))])
        scripted(sc, "WallFoot", "Area2D", "res://scenes/world/ledge.gd", WALL_X + 10, GARDEN_Y,
                 [("kind", q("mantle")), ("top", v(0, -84)), ("climbable", "false"),
                  ("refuse_line", q("ch01_jamie:wall")), ("reach", v(50, 36))])
        # The shed, against the wall on No. 10's side.
        sprite(sc, "Shed", "garden/shed", SHED_X, GARDEN_Y - 4 - 60 + 4)
        solid(sc, "ShedRoof", SHED_X + 4, GARDEN_Y - 58, 72, 4, one_way=True)
        scripted(sc, "ShedClimb", "Area2D", "res://scenes/world/ledge.gd", SHED_X + 4, GARDEN_Y,
                 [("kind", q("mantle")), ("top", v(0, -58)), ("reach", v(36, 40))])
        # Bins on No. 12's side: a step back up.
        sprite(sc, "GardenBins", "street/bins", GARDEN_BINS_X, GARDEN_Y - 24)
        solid(sc, "GardenBinsTop", GARDEN_BINS_X + 2, GARDEN_Y - 22, 28, 22)
        scripted(sc, "BinsClimb", "Area2D", "res://scenes/world/ledge.gd", GARDEN_BINS_X + 30, GARDEN_Y,
                 [("kind", q("mantle")), ("top", v(-6, -22)), ("reach", v(30, 36))])
        scripted(sc, "SayWall", "Area2D", "res://scenes/world/story_trigger.gd", WALL_X - 40, GARDEN_Y,
                 [("sequence", q("wall")), ("reach", v(40, 60))])
    for x in MOON_X:
        if in_chunk(x, i):
            scripted(sc, "Moon%d" % x, "PointLight2D", "res://scenes/world/lamp.gd", x, GARDEN_Y - 150,
                     [("radius", "320.0"), ("strength", "0.12"), ("color", col(0.62, 0.7, 0.92)),
                      ("energy", "1.7"), ("height", "140.0")])
    if in_chunk(620, i):
        sprite(sc, "WashingLine", "garden/washing_line", 610, GARDEN_Y - 4 - 56 + 4)
    if in_chunk(1120, i):
        sprite(sc, "Bike", "garden/bike", 1110, GARDEN_Y - 18 + 2)

    # ---- inside No. 14
    if in_chunk(HOME, i):
        scripted(sc, "House14", "Node2D", "res://scenes/world/house_section.gd", HOME, INSIDE_Y,
                 [("front_pair", q("front14")), ("back_pair", q("back14")), ("grate_pair", q("grate14"))])
        scripted(sc, "SayHome", "Area2D", "res://scenes/world/story_trigger.gd", HOME + 112, INSIDE_Y,
                 [("sequence", q("home")), ("sets_flag", q("home")), ("reach", v(208, 60))])
        scripted(sc, "SayTV", "Area2D", "res://scenes/world/story_trigger.gd", HOME + 132, INSIDE_Y,
                 [("sequence", q("tv")), ("requires_flag", q("home")), ("reach", v(50, 60))])
        scripted(sc, "SayJamie", "Area2D", "res://scenes/world/story_trigger.gd", HOME + 112, INSIDE_Y - 80,
                 [("sequence", q("jamies_room")), ("requires_flag", q("home")), ("reach", v(80, 60))])

    # ---- loose things
    pk = sc.res("PackedScene", "res://scenes/props/pickup.tscn")
    for n, (item, x, y) in enumerate(PICKUPS):
        if in_chunk(x, i):
            sc.node("Pickup_%s_%d" % (item, n), None, ".", [("position", v(x, y)), ("item", q(item))], instance=pk)
    zs = sc.res("PackedScene", "res://scenes/zombie/zombie.tscn")
    for zid, x, y, patrol in ZOMBIES:
        if in_chunk(x, i):
            sc.node("Zombie_" + zid, None, ".", [("position", v(x, y)), ("persist_id", q(zid)),
                                                ("patrol", "%g" % patrol)], instance=zs)
    if not any(in_chunk(z[1], i) for z in ZOMBIES):
        sc.ext = [e for e in sc.ext if "zombie.tscn" not in e]
    if not any(in_chunk(p[1], i) for p in PICKUPS):
        sc.ext = [e for e in sc.ext if "pickup.tscn" not in e]
    sc.write(os.path.join(OUT, "chunk_%d.tscn" % i))


# --------------------------------------------------------------------- area

def backdrop(sc, name, floor_y, mat):
    """Sky + skyline for one lane, behind everything (z -10), scrolling slowly
    sideways (Parallax2D). The skyline's foot hides behind the roofs."""
    sc.node(name, "Parallax2D", ".", [("z_index", "-10"), ("scroll_scale", v(0.12, 1)),
                                      ("repeat_size", v(640, 0)), ("repeat_times", "3")])
    sc.node("Night", "ColorRect", name, [("material", mat), ("offset_top", str(floor_y - 900)),
                                         ("offset_right", "640"), ("offset_bottom", str(floor_y + 120)),
                                         ("color", col(0.02, 0.024, 0.035))])
    for k in range(2):
        sc.node("Sky%d" % k, "Sprite2D", name, [
            ("material", mat), ("position", v(k * 320, floor_y - 420)),
            ("texture", sc.res("Texture2D", "res://art/street/sky.png")), ("centered", "false")])
    sc.node("Skyline", "Sprite2D", name, [
        ("material", mat), ("position", v(0, floor_y - 320)),
        ("texture", sc.res("Texture2D", "res://art/street/skyline.png")), ("centered", "false")])


def build_area():
    sc = Scene()
    sc.node("HazelRoad", "Node2D", None, [("script", sc.res("Script", "res://scenes/world/area.gd")),
                                          ("area_name", q("hazel road")), ("chunk_width", "%g" % CHUNK_W),
                                          ("chunk_count", str(CHUNKS)),
                                          ("chunk_pattern", q("res://areas/hazel_road/chunk_%d.tscn"))])
    sc.nodes[0] = sc.nodes[0].replace(' parent="None"', "")
    sc.node("Darkness", "CanvasModulate", ".", [("color", col(0.42, 0.44, 0.55))])
    mat = unshaded(sc)
    backdrop(sc, "SkyStreet", STREET_Y, mat)
    backdrop(sc, "SkyGarden", GARDEN_Y, mat)
    backdrop(sc, "SkyInside", INSIDE_Y + 40, mat)
    sc.node("Chunks", "Node2D", ".", [("z_index", "0")])
    sc.node("Spawns", "Node2D", ".")
    sc.node("start", "Marker2D", "Spawns", [("position", v(110, STREET_Y))])
    sc.node("garden", "Marker2D", "Spawns", [("position", v(700, GARDEN_Y))])
    sc.node("home", "Marker2D", "Spawns", [("position", v(HOME + 60, INSIDE_Y))])
    cz = sc.res("Script", "res://scenes/camera/camera_zone.gd")
    sc.node("CameraStreet", "Node2D", ".", [("position", v(-20, STREET_Y - 430)), ("script", cz),
                                            ("size", v(WORLD_W - 160, 530))])
    sc.node("CameraGarden", "Node2D", ".", [("position", v(GARDEN_X0 - 24, GARDEN_Y - 430)), ("script", cz),
                                            ("size", v(GARDEN_X1 - GARDEN_X0 + 48, 530))])
    sc.node("ChunkStreamer", "Node", ".", [("script", sc.res("Script", "res://scenes/world/chunk_streamer.gd"))])
    sc.write(os.path.join(OUT, "hazel_road.tscn"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    build_area()
    for i in range(CHUNKS):
        build_chunk(i)
