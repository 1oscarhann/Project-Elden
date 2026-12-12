#!/usr/bin/env python3
"""Procedural art for hold my hand. Run from anywhere:

    python3 tools/gen_art.py            # everything
    python3 tools/gen_art.py humans     # just one module

Writes every texture into art/: a PNG, a normal map (_n.png) and a Godot
CanvasTexture (.tres) for each, so PointLight2D shades everything. Standard
library only; deterministic (same output every run).

  tools/art/core.py      canvas + height channel, Bayer dithering, noise, writer
                         (kept from Night Shift as-is)
  tools/art/palette.py   colour ramps per region (red is the only saturated one)
  tools/art/humans.py    the shared body base: the player, zombies (+ .json anim tables)
  tools/art/street.py    town at night: ground, terrace fronts, streetlights, cars, sky
  tools/art/garden.py    back gardens: rear walls, fences, shed, lawn
  tools/art/interior.py  the house cross-section (+ .json layout for collision)
  tools/art/props.py     throwables, candle, ladder, shards
  tools/art/clutter.py   street clutter: bins, sofa, mattress, wardrobe, bus stop, tape, litter
  tools/art/foreground.py  dark foreground silhouettes (hedges, railings, lamp posts)
  tools/art/vehicles.py  the line's kit: patrol 4x4, floodlight truck, wheels, floodlight
                         stand, muzzle flash (+ .json anchors for lights and wheels)
  tools/art/portraits.py close-ups at 1 texel = 1 px, relief + material, lit at runtime in
                         bands (Marsh's face, beat e)
  tools/art/country.py   out of town (chapter two): the bypass, banks, hedges, fields, lanes,
                         the overpass, skies by night and at dawn, far hills, the line's camp
  tools/art/jam.py       the evacuation jam: cars with the doors open, the looted van, the
                         burnt-out car, fire, smoke, dropped things, stencils, the crossroads'
                         mark (+ .json anchors per car)
  tools/art/petrol.py    the petrol station: shop front, canopy, pumps, price sign, forecourt,
                         the shop in cross-section (+ interior/petrol.json layout)
  tools/art/farm.py      the farm: farmhouse and barn fronts, bales, trough, yard lamp, and both
                         in cross-section (+ interior/farmhouse.json, interior/barn.json)
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from art import humans, street, garden, interior, props, clutter, foreground, vehicles, portraits  # noqa: E402
from art import country, jam, petrol, farm  # noqa: E402

MODULES = {"humans": humans, "street": street, "garden": garden, "interior": interior, "props": props,
           "clutter": clutter, "foreground": foreground, "vehicles": vehicles,
           "portraits": portraits, "country": country, "jam": jam, "petrol": petrol, "farm": farm}


def main():
    names = sys.argv[1:] or list(MODULES)
    for n in names:
        MODULES[n].build()


if __name__ == "__main__":
    main()
