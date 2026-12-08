# Night Shift → hold my hand: what was kept, adapted and removed

> The game was called HOLLOWAY when this audit was written; it's now **hold my hand**
> (names in `data/names.json`). The working folder is still `holloway/`.

Night Shift ("it's warm down here") was a single-location underground horror
slice: a torch, one creature, a VHS tape layer and a set-piece ending.
hold my hand keeps its whole presentation stack and rebuilds the game layer on top
of it for a side-on, streamed, multi-lane zombie story.

## Kept (as is, or near enough)

| What | Where now | Notes |
|---|---|---|
| Display settings | `project.godot` | 640x360 → 1280x720 integer scale, nearest filter, 2D transform/vertex snap |
| Theme + fonts | `ui/theme.tres`, `fonts/` | PixelifySans (display, captions), VT323; OFL texts alongside |
| Art pipeline core | `tools/art/core.py` | byte-identical: ramps, Bayer dithering, normal-map baking, CanvasTexture `.tres` writer |
| Light textures | `scripts/core/light_textures.gd` | radial textures for every Lamp |
| Menus | `scenes/ui/menu_list.gd`, `game_fonts.gd`, `brightness_screen.gd` + shader | unchanged |
| Settings menu | `scenes/ui/settings_menu.gd` | "creature" volume renamed to "zombies" |
| Boot card | `scenes/boot/` | new warning text |
| Licences | `licenses/` | Godot + third-party notices |
| Audio files | `audio/creature`, `audio/engine` | the creature sounds now voice the zombies (groan, growl, notice, drag, distant moans, through-wall) |

## Adapted

| Night Shift | hold my hand | What changed |
|---|---|---|
| `Settings` | `autoload/settings.gd` | new rebindable actions (sprint, crouch, jump, attack, aim), gamepad bindings saved, "finished the game" flag removed |
| `AudioDirector` | `autoload/audio_director.gd` | buses renamed (Zombies, WorldZombies), new Muffled bus for sounds from another lane, per-lane reverb, new synths (glass, thud, swing, hit, door, land, pickup) |
| `Narrator` + `bottom_text.gd` | `CaptionManager` + `scenes/ui/caption_display.gd` | VT323 narration became film captions: PixelifySans 11, lowercase, tinted speaker names, queue, length-based durations, `???` renames, JSON per chapter |
| `SaveStates` | `SaveManager` | checkpoint states became JSON save slots (auto + manual), safe spots, "not while hunted" rule, persist keys per area object |
| `GameState` | `ChapterManager` | chapters from `data/chapters.json`, story flags, title-card headings |
| `post_fx.gdshader` | same | `keep_red` (red survives desaturation), a red-black `damage` edge, per-lane grain / vignette / desaturate |
| `player.gd` (one big script) | `scenes/player/` hub + 7 components | torch removed. Added: sprint, sneak, climb/vault/mantle, ladders and stairs, melee, throwing, health, grab struggle, hiding with held breath, doors |
| `player_visual.gd` | `scripts/core/sheet_animator.gd` | generic sheet player, shared by the player and the zombies |
| `props/hiding_spot.gd` | `scenes/world/hiding_spot.gd` | kinds (car, doorway, cupboard, under stairs), z-sorting behind the cover, breath noise |
| `props/stairs.gd` | `scenes/world/climb_path.gd` | ladders + stairs, used by both the player and the zombies |
| `debug_gizmos.gd` | `scenes/ui/debug_draw.gd` | F3: noise rings, zombie state and awareness, sight lines |
| `pause_menu.gd`, `controls.gd` | same | save (safe spots only) / load entries, new control list |
| `main.gd` | `scenes/main/main.gd` | chapter flow: title card → area streams in behind the black → autosave → intro captions |
| `tools/art/player.py` | `tools/art/humans.py` | one body base for humans and zombies (only skin, clothes and pose change) |
| `tools/art/palette.py` | same | new ramps: town at night, estates/back gardens, house interiors, countryside, the line, the crossroads' camps. Red stays the only saturated colour |
| `tools/art/tiles.py`, `props.py` | `street.py`, `garden.py`, `interior.py`, `props.py` | terraces, cars, streetlights, gardens, the No. 14 cross-section, bottles, bricks, blood |
| `title.gd` | `scenes/title/` | the title (from names.json) over a sodium-lit street |

## Removed

- **The torch** (`torch.gd`) and everything aimed by it. The game is lit by the world, not by the player.
- **Night Shift's creatures** (cable creature, spider, ceiling arm, lure, water creature, wedged thing) and their procedural animation (`scripts/anim`: IK, verlet chains). The one zombie replaces them.
- **Level scripts:**
  - `act0`, descent, flood and flood director
  - temperature, heat shimmer, tunnel squeeze
  - the scream and voice directors, the tileset builder
- **Zone 4, the ending, the VHS / PS1 tape layer** and the shop props: CCTV, checklist, camcorder, breaker, fuse sign, shop tasks.
- **Scream audio (pixabay)**: not copied (no use for it yet).
- **Tools for removed content:** the flesh, ending and tape generators, `write_controls`, `write_licenses`.

## Why a subfolder

This repo (Project-Elden) holds a different project at its root (the cozy
island game, with its own CLAUDE.md). The game was built in `holloway/` so
nothing of that project was touched. Open `holloway/project.godot` in Godot.
