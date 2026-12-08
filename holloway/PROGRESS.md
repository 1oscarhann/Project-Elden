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
- [x] Smoke test: 39/39 passing (`tests/smoke.tscn`), screenshots in `docs/screens/`.

### To confirm before Phase 2
- The protagonist's name is **Mae**. That's an assumption from the example caption.
- Hazel Road is a **test layout**, not the final prologue.

### Known limits (fine for now, noted for later)
- A zombie that's saved while its chunk is unloaded only reappears once that chunk streams in.
- `tools/build_area.py` overwrites `areas/hazel_road/*.tscn`: edit the generator, not the scenes.
- One zombie archetype (`zombie_a`), and no hordes yet. Noise already uses radii, so hordes can listen to the same signal.

## Next: Phase 2 (not started)
To be specced: the real prologue (Jamie, the scratch, Holloway), more zombie variety, and the start of hordes.
