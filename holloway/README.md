# hold my hand

*it's only a scratch.*

A 2D side-on zombie story game, 1 to 2 hours long, in **Godot 4.4 (GDScript)**.
Built from a copy of Night Shift: same look, same pipeline. See `docs/AUDIT.md`.

The working folder is still `holloway/` (the old working title). Every proper
name in the game lives in `data/names.json`.

**Run it:** open `holloway/project.godot` in Godot 4.4+ and press F5. Then pick
"new game" on the title screen.

## Phase 2.5: Hazel Road, the prologue's level (no script yet)

```
the boot card → title → new game → "chapter one / jamie" → inside No. 14
```

The whole of chapter one's level, west to east, playable without its scenes
(those are 2.6, so there are no captions apart from two refusals):

| | |
|---|---|
| ![home](docs/screens/31_home.png) | **No. 14.** You start downstairs with Jamie. The under-stairs cupboard and the wardrobe upstairs are the hide-and-seek spots. |
| ![pryce](docs/screens/33_pryce.png) | **The street.** Mr Pryce under the lamp between you and the ginnel. A bottle outside the door (and one in the kitchen). |
| ![cordon](docs/screens/35_cordon.png) | **The cordon.** The line's barrier across the road at No. 22, a crashed car against it. You won't climb it. |
| ![gardens](docs/screens/37_wall_top.png) | **The gardens**, through ginnel A (18/20): a fence, the shed roof, the wall, another fence. Jamie takes the same way. |
| ![gate](docs/screens/38_the_gate.png) | **The gate** at ginnel B (26/28), back to the street past the cordon. The scratch happens here in 2.6. |
| ![evac](docs/screens/40_evacuation_point.png) | **The evacuation point.** Two floodlights, the patrol 4x4, two soldiers, Marsh, the truck with its flood on, and the barrier. |

### What to test

1. **New game** starts chapter one inside No. 14, with Jamie.
2. **Out of the front door** (e at the door). It should be the door that takes the e, not Jamie's hand.
3. **Mr Pryce.**
   - Pick up the bottle by your door.
   - Throw it back the way you came, then hide behind the car (560) as he goes to look.
   - Then get to the ginnel.
4. **The cordon.** Walk on past the ginnel: the road's shut. Jump at it to hear why.
5. **The gardens.** Through the ginnel, then over the fence, up the shed, onto the wall, down the other side, and over the next fence. Jamie should come every step of the way.
6. **The gate.** Back out to the street, then walk to the floodlights. The soldiers and Marsh just stand there for now. The barrier is the end.
7. **Retry checkpoints.** They're hidden and save quietly:
   - on the doorstep (before c)
   - in the last garden (before d)
   - back on the street past the gate (before e)

   Die after one (get grabbed and lose the struggle) and you're back at it, with Jamie.

## The sandbox (Phase 1's test area)

Phase 1's Hazel Road, frozen as `areas/sandbox/` so the smoke test never
moves. It's a hidden chapter: in a debug build, press **F2 on the title
screen** to play it.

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

### Automated tests

```bash
godot --headless --path holloway res://tests/smoke.tscn   # the sandbox: every system
godot --headless --path holloway res://tests/walk.tscn    # hazel road, end to end
```

**walk** (41 checks) plays chapter one's level with real inputs. It covers:
- out of the front door
- the bottle and the car past Mr Pryce
- the cordon
- the ginnel
- the fence, shed, wall and fence, with Jamie on each
- the gate
- the evacuation point (the floods, the line's actors)
- the three checkpoints
- dying back to the last one

**smoke** runs 88 checks: the title screen and names, the title card, captions, streaming, noise → alert → search, sight → chase → grab → struggle, melee, hiding, throwing, doors across all three lanes, stairs, ladders, safe-spot save/load, renames, vault/mantle, the back door, Jamie (following, hand in hand, hiding together, catching up, saved), sequences, and the line (soldiers, Marsh, the truck, a gunshot every zombie in range runs at).

Without `--headless` it also writes the screenshots in `docs/screens/`.

## Regenerating

```bash
python3 tools/gen_art.py        # every sprite, tile and normal map
python3 tools/build_area.py     # every area from tools/areas/ (or: build_area.py hazel_road)
```

Docs: `CLAUDE.md` (rules and architecture), `PROGRESS.md`, `CONTROLS.md`, `CREDITS.md`, `docs/AUDIT.md`.
