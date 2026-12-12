#!/usr/bin/env python3
"""Builds areas as Godot scenes, from the layouts in tools/areas/:

    python3 tools/build_area.py               # every area
    python3 tools/build_area.py hazel_road    # just one

  areas/<name>/<name>.tscn     the area root: darkness, skies, spawns, camera
                               zones, the area's actors, the chunk streamer
  areas/<name>/chunk_N.tscn    768 px strips (all three lanes), streamed

A layout (tools/areas/<name>.py) is tables only, every number in world
pixels, so the street, the gardens and the inside of No. 14 line up with the
art (the house numbers come from tools/art/street.py and house14.json).
Re-running it overwrites the scenes: never hand-edit areas/**.

  sandbox      Phase 1's test layout, frozen for the smoke test
  hazel_road   chapter one, the prologue

Lanes (scripts/core/lanes.gd): street floor y=0, gardens y=-1000, inside y=-2000.
"""
import importlib
import os
import random
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
AREAS = ["sandbox", "hazel_road"]

CHUNK_W = 768
FACADE_H = 216
# street.py facade(): the door is x 24..46, the recess 18..52
DOOR_X = 35
KERB = 12                            # street clutter stands with its foot here
ACTORS_JSON = os.path.join(ROOT, "data", "actors.json")
ROAD_Y = 44                          # Vehicle.ROAD_Y: the road line below a lane's floor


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


def occluder(sc, name, x0, y0, x1, y1):
    occ = sc.subres("OccluderPolygon2D", [("polygon", "PackedVector2Array(%d, %d, %d, %d, %d, %d, %d, %d)" % (
        x0, y0, x1, y0, x1, y1, x0, y1))])
    sc.node(name, "LightOccluder2D", ".", [("occluder", occ)])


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


def line(L, key):
    """A refusal or caption line from the layout's dialogue file."""
    return q("%s:%s" % (L.DIALOGUE, key))


def facade_x(L, num):
    for n, _art, x in L.TERRACE:
        if n == num:
            return x
    raise KeyError("no house %d in the terrace" % num)


def build_chunk(L, i):
    sc = Scene()
    sc.node("chunk_%d" % i, "Node2D", None)
    sc.nodes[0] = sc.nodes[0].replace(' parent="None"', "")
    x0, x1 = CHUNK_W * i, CHUNK_W * (i + 1)
    S, G, I = L.STREET_Y, L.GARDEN_Y, L.INSIDE_Y
    last = L.CHUNKS - 1

    # ---- street lane
    sprite(sc, "StreetGround", "street/ground", x0, S - 8, region=(CHUNK_W, 96))
    solid(sc, "StreetFloor", x0, S, CHUNK_W, 64)
    if in_chunk(L.STREET_END[0], i):
        solid(sc, "StreetEndL", L.STREET_END[0], -400, 16, 464)
    if in_chunk(L.STREET_END[1], i) or (i == last and L.STREET_END[1] >= x1):
        solid(sc, "StreetEndR", L.STREET_END[1], -400, 16, 464)
    for num, art, x in L.TERRACE:
        if not in_chunk(x, i):
            continue
        sprite(sc, "No%d" % num, "street/" + art, x, S - 8 - FACADE_H)
        door = x + DOOR_X
        if num in L.DOORWAYS:
            scripted(sc, "Doorway%d" % num, "Area2D", "res://scenes/world/hiding_spot.gd", door, S,
                     [("kind", q("doorway")), ("hide_offset", v(0, -2)), ("hidden_z", "0")])
        if num in L.LOCKED_DOORS:
            scripted(sc, "Door%d" % num, "Area2D", "res://scenes/world/lane_door.gd", door, S,
                     [("locked", "true"), ("locked_line", line(L, L.LOCKED_DOORS[num])), ("sound", q("knock"))])
        if num == 14:
            scripted(sc, "Door14", "Area2D", "res://scenes/world/lane_door.gd", door, S,
                     [("pair_id", q("front14"))])
            # The coal hatch in the pavement.
            sc.node("CoalHatch", "ColorRect", ".", [("offset_left", str(x + 64)), ("offset_top", str(S - 3)),
                                                     ("offset_right", str(x + 77)), ("offset_bottom", str(S - 1)),
                                                     ("color", col(0.03, 0.03, 0.035))])
            scripted(sc, "Hatch14", "Area2D", "res://scenes/world/lane_door.gd", x + 70, S,
                     [("pair_id", q("grate14")), ("sound", q("clunk")), ("crouch_through", "true"),
                      ("reach", v(18, 30))])
    for num, wx, wy, w, h, kind, glow, spill in L.WINDOWS:
        x = facade_x(L, num)
        if in_chunk(x, i):
            props = [("size", v(w, h)), ("kind", q(kind)), ("glow", "%g" % glow)]
            if spill is not None:
                props.append(("spill", "%g" % spill))
            scripted(sc, "Win%d%s" % (num, kind.capitalize()), "Node2D", "res://scenes/world/window_light.gd",
                     x + wx, S - 8 - FACADE_H + wy, props)
    for pair, gx0, gx1, _gate in L.GINNELS:
        if not in_chunk(gx0, i):
            continue
        gx = (gx0 + gx1) // 2
        tag = pair.replace("ginnel", "").replace("_", "").upper()
        sc.node("GinnelDark" + tag, "ColorRect", ".", [("offset_left", str(gx0)), ("offset_top", str(S - 8 - 150)),
                                                        ("offset_right", str(gx1)), ("offset_bottom", str(S - 8)),
                                                        ("color", col(0.015, 0.015, 0.02))])
        sprite(sc, "GinnelLintel" + tag, "garden/wall", gx0, S - 8 - FACADE_H, region=(gx1 - gx0, 66))
        scripted(sc, "Ginnel" + tag, "Area2D", "res://scenes/world/lane_door.gd", gx, S,
                 [("pair_id", q(pair)), ("sound", q("creak")), ("reach", v(40, 40))])
    for x, on, dying in L.STREET_LIGHTS:
        if in_chunk(x, i):
            props = [] if on else [("on", "false")]
            if dying:
                props.append(("dying", "true"))
            scripted(sc, "Lamp%d" % x, "Node2D", "res://scenes/world/street_light.gd", x, S - 4, props)
    for art, x in L.CARS:
        if not in_chunk(x, i):
            continue
        w = 88 if art == "car_hatch" else 102
        sprite(sc, "Car%d" % x, "street/" + art, x - w // 2, 44 - 38, z=1)
        occ = sc.subres("OccluderPolygon2D", [("polygon", "PackedVector2Array(%d, %d, %d, %d, %d, %d, %d, %d)" % (
            x - w // 2 + 6, 22, x + w // 2 - 6, 22, x + w // 2 - 4, 40, x - w // 2 + 4, 40))])
        sc.node("CarShadow%d" % x, "LightOccluder2D", ".", [("occluder", occ)])
        scripted(sc, "BehindCar%d" % x, "Area2D", "res://scenes/world/hiding_spot.gd", x, S,
                 [("kind", q("car")), ("hide_offset", v(-8, 36)), ("hidden_z", "0"), ("reach", v(w - 24, 36))])
    for name, art, x, w, h, hide in L.CLUTTER:
        if not in_chunk(x + w // 2, i):
            continue
        sprite(sc, name, art, x, S + KERB - h, z=1)
        if h >= 20:                      # throws a shadow onto the road
            ox0, ox1 = (x + 59, x + 81) if art == "clutter/bus_stop" else (x + 3, x + w - 3)
            occluder(sc, name + "Shadow", ox0, S + KERB - h + 6, ox1, S + KERB)
        if hide:
            kind, hx, pose, sound, feet = hide
            props = [("kind", q(kind)), ("pose", q(pose)), ("hide_offset", v(0, feet)), ("hidden_z", "0"),
                     ("reach", v(max(26, min(w - 8, 40)), 36))]
            if sound:
                props.append(("sound", q(sound)))
            scripted(sc, "Hide" + name, "Area2D", "res://scenes/world/hiding_spot.gd", x + hx, S, props)
        if art == "clutter/bus_stop":    # the ad panel is still lit
            scripted(sc, "AdPanel", "Node2D", "res://scenes/world/window_light.gd", x + 62, S + KERB - h + 13,
                     [("size", v(16, 46)), ("kind", q("panel")), ("glow", "0.1"), ("spill", "0.7"), ("z_index", "1")])
    if L.TAPE_SPAN and in_chunk(L.TAPE_SPAN[0] + 48, i):
        sprite(sc, "PoliceTape", "clutter/police_tape", L.TAPE_SPAN[0], S + L.TAPE_SPAN[1], z=1)
    if L.TAPE_DOOR and in_chunk(L.TAPE_DOOR[0], i):
        sprite(sc, "TapeDoor", "clutter/tape_cross", L.TAPE_DOOR[0], S + L.TAPE_DOOR[1])
    count, seed, lx0, lx1 = L.LITTER
    rng = random.Random(seed)
    for k in range(count):
        lx = rng.randrange(lx0, lx1)
        on_road = rng.random() < 0.45
        ly = rng.randrange(24, 70) if on_road else rng.randrange(3, 11)
        frame = rng.randrange(8)
        if not in_chunk(lx, i) or any(a <= lx <= b for a, b in L.LITTER_AVOID):
            continue
        sc.node("Litter%d" % k, "Sprite2D", ".", [
            ("position", v(lx, S + ly - 5)), ("centered", "false"), ("hframes", "8"), ("frame", str(frame)),
            ("flip_h", "true" if rng.random() < 0.5 else "false"),
            ("texture", sc.res("Texture2D", "res://art/clutter/litter.tres"))])
    for name, x in L.BARRIERS:
        if in_chunk(x + 60, i):
            sprite(sc, name, "street/barrier", x, 50 - 64, z=1)
    for name, x, refuse in L.BLOCKS:
        if not in_chunk(x + 60, i):
            continue
        # The barrier, a wall you can't get through, and what you say if you try.
        sprite(sc, name, "street/barrier", x, 50 - 64, z=1)
        solid(sc, name + "Block", x + 40, -400, 16, 464)
        if refuse:
            scripted(sc, name + "Foot", "Area2D", "res://scenes/world/ledge.gd", x + 48, S,
                     [("kind", q("mantle")), ("top", v(0, -60)), ("climbable", "false"),
                      ("refuse_line", line(L, refuse)), ("reach", v(60, 36))])

    # ---- garden lane
    gx0, gx1 = max(x0, L.GARDEN_X0), min(x1, L.GARDEN_X1)
    if gx0 < gx1:
        sprite(sc, "GardenGround", "garden/ground", gx0, G - 4, region=(gx1 - gx0, 48))
        solid(sc, "GardenFloor", gx0, G, gx1 - gx0, 64)
    if in_chunk(L.GARDEN_X0, i):
        solid(sc, "GardenEndL", L.GARDEN_X0 - 16, G - 400, 16, 464)
        sprite(sc, "GardenWallL", "garden/wall", L.GARDEN_X0 - 20, G - 4 - 84)
    if in_chunk(L.GARDEN_X1 - 1, i):
        solid(sc, "GardenEndR", L.GARDEN_X1, G - 400, 16, 464)
        sprite(sc, "GardenWallR", "garden/wall", L.GARDEN_X1, G - 4 - 84)
    for k, (num, _art, x) in enumerate(L.TERRACE):
        if num not in L.GARDEN_HOUSES or not in_chunk(x, i):
            continue
        sprite(sc, "Back%d" % num, "garden/rear_" + ("a" if k % 2 == 0 else "b"), x, G - 4 - FACADE_H)
        if num == 14 and L.HOME_BACK_DOOR:
            scripted(sc, "BackDoor14", "Area2D", "res://scenes/world/lane_door.gd", x + 201, G,
                     [("pair_id", q("back14"))])
    for num, wx, wy, w, h, kind, glow, spill in L.GARDEN_WINDOWS:
        x = facade_x(L, num)
        if in_chunk(x, i):
            props = [("size", v(w, h)), ("kind", q(kind)), ("glow", "%g" % glow)]
            if spill is not None:
                props.append(("spill", "%g" % spill))
            scripted(sc, "Win%dBack" % num, "Node2D", "res://scenes/world/window_light.gd",
                     x + wx, G - 4 - FACADE_H + wy, props)
    for pair, gx0_, gx1_, gate in L.GINNELS:
        if not in_chunk(gx0_, i):
            continue
        gx = (gx0_ + gx1_) // 2
        tag = pair.replace("ginnel", "").replace("_", "").upper()
        if gate:
            sprite(sc, "GinnelGate" + tag, "garden/gate", gx - 20, G - 4 - 64 + 2)
        scripted(sc, "GinnelBack" + tag, "Area2D", "res://scenes/world/lane_door.gd", gx, G,
                 [("pair_id", q(pair)), ("sound", q("creak")), ("reach", v(40, 40))])
    for x in L.FENCES:
        if not in_chunk(x, i):
            continue
        sprite(sc, "Fence%d" % x, "garden/fence", x - 12, G - 4 - 56 + 4)
        solid(sc, "FenceBlock%d" % x, x - 3, G - 50, 6, 50)
        scripted(sc, "FenceVault%d" % x, "Area2D", "res://scenes/world/ledge.gd", x, G,
                 [("kind", q("vault")), ("top", v(0, -52)), ("land_distance", "16.0"), ("reach", v(48, 40))])
    if L.WALL and in_chunk(L.WALL[0], i):
        wall_x, shed_x, bins_x, refuse = L.WALL
        sprite(sc, "Wall", "garden/wall", wall_x, G - 4 - 84 + 4)
        solid(sc, "WallBlock", wall_x, G - 84, 20, 84)
        scripted(sc, "WallTop", "Area2D", "res://scenes/world/ledge.gd", wall_x + 10, G - 52,
                 [("kind", q("mantle")), ("top", v(0, -32)), ("reach", v(64, 48))])
        scripted(sc, "WallFoot", "Area2D", "res://scenes/world/ledge.gd", wall_x + 10, G,
                 [("kind", q("mantle")), ("top", v(0, -84)), ("climbable", "false"),
                  ("refuse_line", line(L, refuse)), ("reach", v(50, 36))])
        # The shed against the wall on the near side; the roof's a way up.
        sprite(sc, "Shed", "garden/shed", shed_x, G - 4 - 60 + 4)
        solid(sc, "ShedRoof", shed_x + 4, G - 58, 72, 4, one_way=True)
        scripted(sc, "ShedClimb", "Area2D", "res://scenes/world/ledge.gd", shed_x + 4, G,
                 [("kind", q("mantle")), ("top", v(0, -58)), ("reach", v(36, 40))])
        # Bins on the far side: a step back up.
        sprite(sc, "GardenBins", "street/bins", bins_x, G - 24)
        solid(sc, "GardenBinsTop", bins_x + 2, G - 22, 28, 22)
        scripted(sc, "BinsClimb", "Area2D", "res://scenes/world/ledge.gd", bins_x + 30, G,
                 [("kind", q("mantle")), ("top", v(-6, -22)), ("reach", v(30, 36))])
    for x in L.MOON_X:
        if in_chunk(x, i):
            scripted(sc, "Moon%d" % x, "PointLight2D", "res://scenes/world/lamp.gd", x, G - 150,
                     [("radius", "320.0"), ("strength", "0.12"), ("color", col(0.62, 0.7, 0.92)),
                      ("energy", "1.7"), ("height", "140.0")])
    for name, art, x, dy in L.GARDEN_PROPS:
        if in_chunk(x + 10, i):
            sprite(sc, name, art, x, G + dy)

    # ---- inside No. 14
    if in_chunk(L.HOME, i):
        props = [("front_pair", q("front14")), ("back_pair", q("back14" if L.HOME_BACK_DOOR else "")),
                 ("grate_pair", q("grate14"))]
        exit_lock = getattr(L, "HOME_EXIT_LOCK", None)
        if exit_lock:
            props += [("exit_flag", q(exit_lock[0])), ("exit_locked_line", line(L, exit_lock[1]))]
        scripted(sc, "House14", "Node2D", "res://scenes/world/house_section.gd", L.HOME, I, props)

    # ---- story: triggers, checkpoints
    for name, x, y, props in L.TRIGGERS:
        if not in_chunk(x, i):
            continue
        out = [("dialogue", q(L.DIALOGUE))]
        for k, val in props.items():
            out.append((k, v(*val) if isinstance(val, tuple) else q(val)))
        scripted(sc, name, "Area2D", "res://scenes/world/story_trigger.gd", x, y, out)
    for cid, x, y, reach in L.CHECKPOINTS:
        if in_chunk(x, i):
            scripted(sc, "Checkpoint_" + cid, "Area2D", "res://scenes/world/checkpoint.gd", x, y,
                     [("id", q(cid)), ("reach", v(*reach))])

    # ---- loose things
    pk = sc.res("PackedScene", "res://scenes/props/pickup.tscn")
    for n, (item, x, y) in enumerate(L.PICKUPS):
        if in_chunk(x, i):
            sc.node("Pickup_%s_%d" % (item, n), None, ".", [("position", v(x, y)), ("item", q(item))], instance=pk)
    zs = sc.res("PackedScene", "res://scenes/zombie/zombie.tscn")
    for z in L.ZOMBIES:
        zid, x, y, patrol = z[:4]
        if in_chunk(x, i):
            props = [("position", v(x, y)), ("persist_id", q(zid)), ("patrol", "%g" % patrol)]
            if len(z) > 4:
                props.append(("skin", q(z[4])))       # zombie_hivis, zombie_farm, zombie_line
            sc.node("Zombie_" + zid, None, ".", props, instance=zs)
    if not any(in_chunk(z[1], i) for z in L.ZOMBIES):
        sc.ext = [e for e in sc.ext if "zombie.tscn" not in e]
    if not any(in_chunk(p[1], i) for p in L.PICKUPS):
        sc.ext = [e for e in sc.ext if "pickup.tscn" not in e]
    sc.write(os.path.join(out_dir(L), "chunk_%d.tscn" % i))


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


def foreground(sc, name, floor_y, strip, posts, mat):
    """Dark shapes between the camera and the lane, sliding past faster than
    the world (scroll_scale 1.5). Unshaded near-black silhouettes. The lane's
    camera zone stops 100 px below its floor, so the strip's foot sits just
    under the bottom of the screen and the posts run off the top."""
    bottom = floor_y + 104
    sc.node(name, "Parallax2D", ".", [("z_index", "20"), ("scroll_scale", v(1.5, 1)),
                                      ("repeat_size", v(1024, 0)), ("repeat_times", "3")])
    sc.node("Strip", "Sprite2D", name, [("material", mat), ("position", v(0, bottom - 96)), ("centered", "false"),
                                        ("texture", sc.res("Texture2D", "res://art/%s.png" % strip))])
    for k, (art, x) in enumerate(posts):
        sc.node("Post%d" % k, "Sprite2D", name, [("material", mat), ("position", v(x, bottom - 384)),
                                                 ("centered", "false"),
                                                 ("texture", sc.res("Texture2D", "res://art/%s.png" % art))])


def _gd(val):
    """A Python value as a Godot property value."""
    if isinstance(val, bool):
        return "true" if val else "false"
    if isinstance(val, (int, float)):
        return "%g" % val
    return q(val)


def actors(sc, L):
    """The area's Actors: people and things standing there from the start,
    from data/actors.json (the same defs the spawn step uses). Sequences find
    them by name (SequencePlayer.actor falls back to Area.actor)."""
    if not L.ACTORS:
        return
    import json
    with open(ACTORS_JSON) as f:
        defs = json.load(f)
    sc.node("Actors", "Node2D", ".")
    # A floor of their own, always there: the people would fall through the
    # street before its chunk streams in (the evacuation point's a long way
    # from where you start).
    xs = [a[2] for a in L.ACTORS]
    solid(sc, "ActorsFloor", min(xs) - 96, L.STREET_Y, max(xs) - min(xs) + 192, 64)
    sc.nodes[-1] = sc.nodes[-1].replace('parent="."', 'parent="Actors"')
    for name, what, x, y, props in L.ACTORS:
        d = defs[what]
        if y is None:
            y = L.STREET_Y + (ROAD_Y if d.get("road") else 0)
        out = [("position", v(x, y))]
        merged = dict(d.get("set", {}))
        merged.update(props)
        for k, val in merged.items():
            out.append((k, _gd(val)))
        if "scene" in d:
            sc.node(name, None, "Actors", out, instance=sc.res("PackedScene", d["scene"]))
        else:
            sc.node(name, "Node2D", "Actors", out[:1] + [("script", sc.res("Script", d["script"]))] + out[1:])


def hordes(sc, L):
    """The layout's HORDES: (id, x, y, from_x, to_x, skins, spread), one member
    per skin. Each is a Horde under Hordes/, always loaded: it spawns its members
    onto whatever ground is loaded and saves them itself (scenes/zombie/horde.gd)."""
    hs = getattr(L, "HORDES", ())
    if not hs:
        return
    scr = sc.res("Script", "res://scenes/zombie/horde.gd")
    sc.node("Hordes", "Node", ".")
    for hid, x, y, x0, x1, skins, spread in hs:
        sc.node("Horde_" + hid, "Node", "Hordes", [
            ("script", scr), ("horde_id", q(hid)), ("lane_y", "%g" % y), ("anchor_x", "%g" % x),
            ("from_x", "%g" % x0), ("to_x", "%g" % x1),
            ("skins", "PackedStringArray(%s)" % ", ".join(q(k) for k in skins)), ("spread", "%g" % spread)])


def out_dir(L):
    return os.path.join(ROOT, "areas", L.NAME)


def build_area(L):
    sc = Scene()
    world_w = CHUNK_W * L.CHUNKS
    sc.node(L.ROOT, "Node2D", None, [("script", sc.res("Script", "res://scenes/world/area.gd")),
                                     ("area_name", q(L.TITLE)), ("chunk_width", "%g" % CHUNK_W),
                                     ("chunk_count", str(L.CHUNKS)),
                                     ("chunk_pattern", q("res://areas/%s/chunk_%%d.tscn" % L.NAME))])
    sc.nodes[0] = sc.nodes[0].replace(' parent="None"', "")
    sc.node("Darkness", "CanvasModulate", ".", [("color", col(0.42, 0.44, 0.55))])
    mat = unshaded(sc)
    backdrop(sc, "SkyStreet", L.STREET_Y, mat)
    backdrop(sc, "SkyGarden", L.GARDEN_Y, mat)
    backdrop(sc, "SkyInside", L.INSIDE_Y + 40, mat)
    sc.node("Chunks", "Node2D", ".", [("z_index", "0")])
    foreground(sc, "ForegroundStreet", L.STREET_Y, "fg/street_strip", L.FOREGROUND_STREET, mat)
    foreground(sc, "ForegroundGarden", L.GARDEN_Y, "fg/garden_strip", L.FOREGROUND_GARDEN, mat)
    sc.node("Spawns", "Node2D", ".")
    for name, (x, y) in L.SPAWNS.items():
        sc.node(name, "Marker2D", "Spawns", [("position", v(x, y))])
    cz = sc.res("Script", "res://scenes/camera/camera_zone.gd")
    cam0, cam1 = getattr(L, "CAMERA_STREET", (-20, L.STREET_END[1]))
    sc.node("CameraStreet", "Node2D", ".", [("position", v(cam0, L.STREET_Y - 430)), ("script", cz),
                                            ("size", v(cam1 - cam0, 530))])
    sc.node("CameraGarden", "Node2D", ".", [("position", v(L.GARDEN_X0 - 24, L.GARDEN_Y - 430)), ("script", cz),
                                            ("size", v(L.GARDEN_X1 - L.GARDEN_X0 + 48, 530))])
    actors(sc, L)
    hordes(sc, L)
    sc.node("ChunkStreamer", "Node", ".", [("script", sc.res("Script", "res://scenes/world/chunk_streamer.gd"))])
    sc.write(os.path.join(out_dir(L), "%s.tscn" % L.NAME))


def build(name):
    L = importlib.import_module("areas." + name)
    os.makedirs(out_dir(L), exist_ok=True)
    build_area(L)
    for i in range(L.CHUNKS):
        build_chunk(L, i)


if __name__ == "__main__":
    for area in (sys.argv[1:] or AREAS):
        build(area)
