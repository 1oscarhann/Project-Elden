# hold my hand

*it's only a scratch.*

A 2D side-on zombie story game, 1 to 2 hours long, in **Godot 4.4 (GDScript)**.
Built from a copy of Night Shift: same look, same pipeline. See `docs/AUDIT.md`.

The working folder is still `holloway/` (the old working title). Every proper
name in the game lives in `data/names.json`.

**Run it:** open `holloway/project.godot` in Godot 4.4+ and press F5. Then pick
"new game" on the title screen.

## Phase 1: the test area (Hazel Road, chapter one)

```
the boot card → title → new game → "chapter one / jamie" → Hazel Road
```

The street wakes up to the line's megaphone (`???`). Home is No. 14.

| Screenshot | What it shows |
|---|---|
| ![title](docs/screens/01_title_card.png) | chapter title card |
| ![street](docs/screens/03_street_terrace.png) | the night street |
| ![inside](docs/screens/07b_tv_caption.png) | No. 14 in cross-section |
| ![gardens](docs/screens/09_wall_top.png) | the back-garden route |

### What to test

1. **Captions.** The intro plays: `???` twice over the megaphone, then `you`. Inside, the TV line renames `???` to `marsh`.
2. **Moving.**
   - Walk (a/d).
   - Sprint (shift): loud, and F3 shows the big noise rings.
   - Sneak (ctrl): quiet and less visible.
3. **The zombie (Mr Pryce, shuffling outside Nos. 14 and 16).**
   - Break a bottle near him: he turns, goes to look, searches, then gives up.
   - If he sees you he chases you. If he catches you he grabs; mash swing to shove him off, or get bitten and turn.
   - Three swings put him down.
4. **Hiding.** Hide behind a car or in a doorway (e) while he walks past. Hold shift to hold your breath when he's on top of you.
5. **Throwing.** Pick up a bottle or brick (e), aim (right mouse), and release.
   - Bottles smash, loud.
   - Bricks thud and can be picked up again.
6. **Inside No. 14.**
   - Go in at the front door (e at the door).
   - Up the stairs, down the cellar ladder.
   - The cellar grate leads back out to the street.
   - The cupboard and under-stairs hiding spots.
   - Jamie's room is a **safe spot**: pause → save.
7. **The back-garden route.**
   - Go through the ginnel gate between Nos. 6 and 8 into the gardens.
   - Vault the fences (space).
   - The wall is too high (you say so in a caption), so go shed roof → wall top → drop down → over the last fence → the back door of No. 14.
   - The bins on the far side are the step back up if you go the other way.
8. **Street clutter (art pass).** Huddle behind the bins (176, 2470) or the dumped sofa (400), crouch behind the mattress on the dying lamp (1182), get in the dumped wardrobe (1770), or hide behind the bus stop's ad panel (2050). The sodium pools light you up; between them you're dark.
9. **Saves.**
   - Chapter start autosaves.
   - Save in Jamie's room, walk off, pause → load: everything is back, including taken pickups and a dead zombie.
   - Dying loads the newest save.

### Automated test

```bash
godot --headless --path holloway res://tests/smoke.tscn
```

It runs 85 checks: the title screen and names, the title card, captions, streaming, noise → alert → search, sight → chase → grab → struggle, melee, hiding, throwing, doors across all three lanes, stairs, ladders, safe-spot save/load, renames, vault/mantle, the back door, Jamie (following, hand in hand, hiding together, catching up, saved), sequences, and the line (soldiers, Marsh, the truck, a gunshot every zombie in range runs at).

Without `--headless` it also writes the screenshots in `docs/screens/`.

## Regenerating

```bash
python3 tools/gen_art.py        # every sprite, tile and normal map
python3 tools/build_area.py     # areas/hazel_road/*.tscn
```

Docs: `CLAUDE.md` (rules and architecture), `PROGRESS.md`, `CONTROLS.md`, `CREDITS.md`, `docs/AUDIT.md`.
