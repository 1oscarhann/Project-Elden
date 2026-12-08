# HOLLOWAY: progress

## Phase 1: structure, player, one zombie, test area. DONE (awaiting confirmation)

- [x] Audit of Night Shift (keep / adapt / remove): `docs/AUDIT.md`
- [x] Autoloads: ChapterManager, CaptionManager, SaveManager, NoiseManager (plus Settings and AudioDirector from Night Shift)
- [x] Player adapted:
  - Torch removed.
  - Walk / sprint (loud) / sneak (quiet).
  - Climb: vault, mantle, ladders, stairs, drop-through.
  - Melee, doors, hiding with held breath, health, grab struggle.
- [x] One zombie with the full state machine:
  - idle/shamble → alerted → chase → attack → search → lose interest
  - plus stagger and dead
- [x] Senses: a sight cone scaled by light and stance, awareness that builds up, and hearing via NoiseManager.
- [x] Noise system: radius per kind, 40% carry into other lanes, F3 visualiser.
- [x] Throwables: bottles smash (loud, glass), bricks thud, bounce, and can be picked up again.
- [x] Test area, Hazel Road (streamed in 4 chunks, no loading):
  - The night street: terraces, sodium lights, cars, doorways.
  - No. 14 in cross-section, enterable: front door, back door, cellar grate, stairs, ladder, two hiding spots, safe spot.
  - The back-garden route: ginnel gate, fences, the wall via the shed roof, the back door.
- [x] Chapter 1 title card (black, white pixel text) → autosave → prologue captions from JSON, including the `???` → `holloway` rename.
- [x] Save/load:
  - Auto at chapter start, manual at safe spots (not while hunted).
  - Restores area, player, pickups, zombies, dropped items, flags and renames.
- [x] Smoke test (`tests/smoke.tscn`), screenshots in `docs/screens/`. Now 42/42 with the art pass checks.

### Changed after Phase 1
- **The protagonist is not Mae: no name at all.**
  - Removed everywhere: the sprite sheet is `player`, and the code comments say "the player" / "you".
  - Jamie's line is now `is that you?`.
  - Captions read `you:` (speaker id `you`).
- **Jamie's captions are warm yellow** (`#e3c25e`).
- **Hazel Road art pass:**
  - **Streetlight pools**: brighter and wider. Each lamp has a sodium oval on the pavement and road, bright to a visible edge (energy 2.0, 380×160 px).
    - Stealth matches it: standing in a pool lights you (`LightSense` reads the oval), and between pools it's dark.
    - A dying lamp's pool dips with it.
  - **Street clutter at the kerb**, nearer the camera than you, so you pass behind it:
    - wheelie bins ×2 (hide), a dumped sofa (hide), an armchair, a mattress on the dying lamp post (hide), a dumped wardrobe (hide inside), the bus stop (hide behind its still-lit ad panel), black bags
    - No. 20 taped off: police tape from an A-board to the bus stop flag, and an X of tape over the door
    - 46 bits of litter
    - Big pieces cast shadows onto the road.
  - **A new `huddle` pose** (24 px tall, against the crouch's 31) for low cover (bins, sofa). Each hiding spot names its pose.
  - **A dark foreground parallax layer** in the street and the gardens, sliding past at 1.5× speed:
    - Street: hedges, railings, a low wall with fence posts, a lamp post and a telegraph pole. Near-black silhouettes with a warm sodium rim.
    - Gardens: fences, shrubs, a gate post, a pole, with a cold moon rim.
  - Fixed: each sprite frame's feet outline used to bleed 1 to 2 px into the cell below, a stray line about 46 px above every pose.

### Decisions for Phase 2 (from the steer)
Full spec: `docs/phases/phase02_jamie.md`.
- **Phase 2 is the real prologue, ch1 "jamie"**, 10 to 15 min. It ends on a **`HOLLOWAY`** title card, not "chapter two".
- **Jamie (9):**
  - Your little brother: cheeky, chatty, scared but hiding it.
  - His own small sprite with a too-big hoodie. Warm yellow captions.
- **The companion system:**
  - He follows, catches up or teleports if stuck, hides when you hide, and goes quiet when you sneak.
  - **Hold hand** (`e`): right behind you, no sprinting.
  - Zombies never target him, except in scripted moments.
- **Beats:**
  - (a) Inside No. 14: mum on a night shift not answering, his drawing, his bad megaphone impression, and the hide-and-seek he starts (the hiding tutorial).
  - (b) The megaphone announces evacuation at the end of the road.
  - (c) Sneaking down Hazel Road together; Jamie suggests the bottle for Mr Pryce; one back-garden detour.
  - (d) Scripted: Pryce lunges, and Jamie shoves you clear and is scratched. `jamie: i'm fine. it's nothing.`
  - (e) The floodlit checkpoint: a soldier finds it, and Holloway walks over.
    - `jamie: i'm fine, i promise, don't.` is a **named line** (`ch01_jamie:last_line`), reused in ch6 and ch7.
    - The player can't stop it: a hard cut to black, one gunshot. Soldiers hold you back as he drives off.
  - (f) Alone on the empty road, the truck lights fading, then the `HOLLOWAY` card.
- **Holloway's close-up**: a 1x pixel drawing with banded light, Night Shift ending style (adapting `ending_paint.py` and the banded `light()` shader).
- **Guns:**
  - The player has none for most of the game: melee, sneak and throw.
  - Guns belong to the Cordon and the Free Roads, and they're **very** loud: radius 900, carrying 80% into other lanes.
  - A **pistol with one bullet** comes much later. Ammo is designed for it now: rounds per weapon, no reserve pool, a cartridge count shown only while aiming.
- **Next:** Phase 2 waits for a go and answers to the spec's open questions: checkpoints, the megaphone rename, the drawing, the hide-and-seek direction, how unavoidable the scratch is, the chalk mark.

### Known limits (fine for now, noted for later)
- A zombie that's saved while its chunk is unloaded only reappears once that chunk streams in.
- `tools/build_area.py` overwrites `areas/hazel_road/*.tscn`: edit the generator, not the scenes.
- One zombie archetype (`zombie_a`), and no hordes yet. Noise already uses radii, so hordes can listen to the same signal.

## Phase 2: Chapter 1 "jamie", the real prologue (SPECCED, not started)
See `docs/phases/phase02_jamie.md` and the decisions above.
