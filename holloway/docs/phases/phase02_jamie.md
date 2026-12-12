# Phase 2: Chapter 1 "jamie", the real prologue

> Status: **BUILT (2.1 to 2.6), awaiting your confirmation.** Built from your Phase 2
> steer, with the names from `data/names.json` (Marsh, the line, the crossroads,
> "hold my hand"), one step at a time. How it turned out, step by step, is in
> `PROGRESS.md`; the script itself is `data/dialogue/ch01_jamie.json` and
> `data/sequences/ch01/`.

## Goal

From the `chapter one / jamie` card to the **`hold my hand`** title card (white lowercase on black): one
continuous, playable prologue of **10 to 15 minutes**, with no loading screens.

The player is **never named**, always `you`. Jamie is the heart of it: the
player has to love him in the first five minutes for the last one to land.

## Decisions (yours, fixed)

### Jamie
- Age 9, your little brother. Cheeky, chatty, scared but hiding it.
- His own sprite: small, in a hoodie that's too big for him.
- Captions in **warm yellow** (`#e3c25e`, already set in `data/speakers.json`).

### Companion system
- He follows you, and catches up or teleports if he gets stuck.
- He hides when you hide, and goes quiet when you sneak.
- **Hold hand**: `e` on Jamie toggles it. He stays right behind you, and you can't sprint.
  - It's the game's title, so it has to feel good: a **hand-in-hand pose** on both sprites (your trailing arm and his raised one meet), and a **soft sound** (cloth, a small breath) on take and let go.
- **Zombies never target him**, except in scripted moments.

### Guns
- You have no gun for most of the game: melee, sneaking and throwing only.
- Guns belong to the line and the crossroads, and they're **very** loud in the noise system.
- Much later you get **one pistol with one bullet**. Not in this phase, but the ammo data and HUD are designed for it now.

### Marsh's close-up
- A **1x pixel drawing** (1 texel = 1 screen pixel) with **banded light**, in Night Shift's ending style.

## Beat sheet

**(a) Inside No. 14, night.**
- Mum is on a night shift and not answering. You call; it rings out.
- Quiet moments, so you get to love him:
  - **His drawing.** He shows it to you.
  - **His terrible megaphone impression:** `jamie: this is {military}. stay in your homes. or else.`
- **Hide-and-seek** that he starts. This is the hiding tutorial:
  - It uses the house's real hiding spots (cupboard, under the stairs).
  - He "seeks" by checking spots one by one, and he finds you if you breathe while he's close. That teaches hold-your-breath.

**(b) The evacuation.** The line's megaphone announces evacuation at the end of the road.

**(c) Down Hazel Road together.**
- Sneaking, mostly holding hands.
- Jamie suggests throwing a bottle to distract Mr Pryce: `jamie: throw something. like in films.`
- One back-garden detour: the gardens route, adapted to two people.

**(d) The scratch (scripted).**
- Mr Pryce lunges. Jamie shoves you clear and gets scratched.
- He hides it: `jamie: i'm fine. it's nothing.`

**(e) The checkpoint.**
- Floodlit, at the end of the road. A soldier finds the scratch.
- Commander Marsh walks over. **The close-up.**
- `jamie: i'm fine, i promise, don't.` This is a **named line**: `ch01_jamie:last_line`.
- The player can't stop it.
- Marsh shoots him: **a hard cut to black, one gunshot**.
- Back from black, soldiers hold you back as he drives off.

**(f) After.**
- You, alone on the empty road. The truck's lights fade into the dark.
- Title card: **`hold my hand`**, white lowercase on black.

## Planted here, paid off later (hard requirements)

| In ch1 | Later |
|---|---|
| `ch01_jamie:last_line` ("i'm fine, i promise, don't."), stored by key, never copied | ch6: Tash says it word for word. ch7: it flashes as you kill him |
| The gunshot: one fixed sound, `gunshot_jamie`, never a random variant | ch7: "the prologue gunshot echoes" |
| Marsh walking over: his footsteps are their own sound, and the walk is framed the same way as ch7's walk down the food queue | ch7: the screen shake builds with each step |
| The close-up: he sees your face | ch8: the letter says he recognised you |
| He drives off | the whole game: you hunt him |

Recommended (not decided): after the shot, before he drives off, he chalks a
mark on the truck's door. That seeds ch8's tally board.

## Systems

### Jamie (`scenes/human/`)
- **`human.gd/.tscn`**, an actor body: CharacterBody2D + SheetAnimator, driven by a brain or a sequence.
  - *Built differently:* Jamie doesn't path. He follows **your route**: every door, fence, ladder or drop you take is a step (`Player.traversed`) and he takes it the same way. Zombies keep their own nav.
- **`companion.gd`**, Jamie's brain:

| Mode | Behaviour |
|---|---|
| FOLLOW | 20 to 40 px behind you; copies your stance (sneaks when you sneak); follows through doors, stairs and ladders after a short beat |
| HOLD HAND | `e` on him toggles it. He's right behind you (8 px), you can't sprint, and he can't get left behind |
| HIDE | when you hide, he hides: in your spot if it has room, else the nearest free spot within 80 px, else crouched in cover beside you |
| CATCH UP | more than 160 px behind, or stuck for 1.5 s: he runs to you. If that fails and neither of you is on screen, he's **teleported** to the last door or ledge you used |
| SCRIPTED | a sequence drives him (the drawing, hide-and-seek, the scratch, the checkpoint) |

- **Zombies never target him.** Senses ignore him, and the brain never picks him. Only a sequence can (beat d).
- **His noise still counts.** His footsteps go through NoiseManager at his stance's radius, so he's a stealth consideration, not a free pass.
- **`HidingSpot.capacity`**: cars, doorways, cupboards and under-stairs hold 2 (he's small).
- **Art** in `tools/art/humans.py`:
  - **Jamie**: the shared body scaled to about 0.72 of the height. His hoodie hangs past his hands, the hood is up some of the time, and the cuffs flap on the walk.
  - Anims: idle, walk, run, crouch, crouch_walk, climb, mantle, huddle, hold-hand idle and walk (the player gets a matching pair), the shove, a hurt flinch, and a "look at this" pose for the drawing.

### Scripted scenes (`scenes/sequence/`)
- **`sequence_player.gd`**: a node in Main (group `sequences`). It plays `data/sequences/ch01/<id>.json`.
- **One small script per step** in `scripts/sequence/steps/`:
  - `say`, `wait`, `wait_flag`, `wait_caption`
  - `move`, `face`, `anim`
  - `camera` (focus, release), `control` (lock, unlock), `restrain`
  - `shake`, `sound`, `noise`, `flag`
  - `spawn`, `despawn`, `vehicle`
  - `cut` (a hard cut to black and back), `fade`, `closeup`, `title_card`, `checkpoint`
- Ch7's effects (aberration, colour drain, heartbeat) come later as new step files, with no edits to the player.
- **You keep control by default.** Only a step that says so takes it away.

### The line, guns, vehicles
- **Soldiers and Marsh** are human actors and scripted only. No soldier AI yet (that's ch3).
  - Fatigues ramp and a **red armband** (red: the one saturated colour).
  - Marsh: long coat, peaked cap, sidearm. His silhouette has to be readable at a glance.
- **Weapons as data** (`data/weapons.json`): kind, noise, damage, `rounds`, `max_rounds`, sound, muzzle. The noise names a `NoiseManager` kind, so the radius lives in one place (an optional `radius` overrides it).
  - **Gunshot noise: radius 900, and it carries into other lanes at 80%** (the default is 40%). A gunshot goes through walls.
  - Zombies treat it as a chase-level alert: they come running, not "go and look".
  - The fixed `gunshot_jamie` sound, plus a variant set for everything else.
- **Ammo and HUD**, designed now for later:
  - A weapon holds a `rounds` count, with **no reserve pool**, so "one pistol, one bullet" is simply `rounds: 1, max_rounds: 6`.
  - No persistent HUD. While you hold a gun and aim, the rounds show as tiny pixel cartridges by the aim arc. With one bullet, that's one cartridge. With none, the gun just clicks.
  - Phase 2 builds the data and the NPC firing only. The player gets no gun.
- **Vehicles** (`scenes/vehicle/`, art in `tools/art/vehicles.py`): a boxy patrol 4x4 (generic, no real make) and the floodlight truck.
  - Headlights are Lamps with shadows; the floodlight is a strong white Lamp.
  - **Red tail lights.** In (f) they're the last colour on screen as they fade.
  - The engine is a noise source (radius 380). Vehicles drive along x via the `vehicle` step.

### Marsh's close-up (`tools/art/portraits.py`, `scenes/closeup/`)
- Adapted from Night Shift's ending:
  - **`tools/ending_paint.py`**: drawings at native resolution, a height field plus a material per pixel, light not baked in.
  - **`warm_ending.gd`**: a `light()` shader that steps N·L into 4 flat bands with a hard highlight.
- Marsh's face is drawn at 1 texel = 1 screen pixel and lit at runtime by the floodlight's direction, in bands, so the light can move across his face as he turns to you.
- Shown by the `closeup` step.

### Captions and data
- `data/dialogue/ch01_jamie.json`, rewritten for beats (a) to (f): `you:`, `jamie:` (yellow), `mum` (no answer), `megaphone` (`???`), `soldier`, `marsh` (speaker id `commander`, name `{villain}`).
- **The megaphone voice is renamed to `{villain}` when he speaks in person** at the checkpoint. Phase 1's TV rename goes.
- `last_line` is referenced by key from other chapters, never duplicated.

### The level
- **Phase 1's test layout moves to `areas/sandbox/`**, so the smoke test keeps a stable playground.
- **`areas/hazel_road/` is rebuilt** for the beats:
  - No. 14's interior has hide-and-seek spots on both floors: the under-stairs cupboard and Jamie's wardrobe.
    - The drawing and the phone are scenes (2.6), not level: the drawing is a 1x close-up drawing like Marsh's, and the phone is your mobile, so there's no prop.
  - The street and gardens route is made for two, plus the scratch spot.
    - Built: the line's cordon shuts the road at No. 22, so it's ginnel A, then the gardens (a fence, the shed and wall, a fence), then the gate at ginnel B, which is the scratch spot.
  - The **evacuation point** at the end of the road: barriers, the floodlit checkpoint, the vehicles.
  - The art pass (bright pools, clutter, foreground parallax) carries over.
- **Saves:**
  - Autosave at chapter start.
  - **Retry checkpoints** (open question 1) before (c), before (d), and before (e). Dying reloads the last one.
  - Nothing saves during a sequence.
  - Jamie's state (mode, position, scratched) is in the save.
- **The end:**
  - The `title_card` step shows `{game}`: `hold my hand`.
  - Ch2 doesn't exist yet, so Phase 2 returns to the title screen after it.

## Build steps (one at a time, test + screenshots after each)

1. **2.1 Jamie.** Sprite, human base, LaneNav, the companion modes including hold hand, `HidingSpot.capacity`, zombies ignoring him.
   - Test: in the sandbox, lead him past Pryce, through the house and gardens, and hide together.
2. **2.2 Sequences.** The player and the step set, plus the `cut` and `title_card` steps.
   - Test: a sandbox demo scene runs start to end, with control locked and unlocked as scripted.
3. **2.3 The line.**
   - Soldier and Marsh art, `weapons.json`, the gunshot noise (900, 80% across lanes), vehicles, floodlights, scripted fire.
   - Test: a gunshot pulls every zombie in range at a run, and the truck drives off.
4. **2.4 The close-up.** `portraits.py` and the banded-light scene.
   - Test: a screenshot of Marsh's face at three light angles.
5. **2.5 The level.** Sandbox split off, Hazel Road rebuilt for (a) to (f), checkpoints.
   - Test: walk it end to end without the script.
6. **2.6 The script.**
   - All dialogue and sequences, hide-and-seek, the drawing, the bottle hint, the scratch, the checkpoint, the ending.
   - A new `tests/prologue.tscn` plays it through at 4× speed and screenshots each beat.
   - As built:
     - **The scratch.** Side-on, Jamie can't push you out of the way without pushing you into Pryce. So he barges past you and gets between you; the swipe meant for you rakes his arm, and you put Pryce down.
     - **Hide-and-seek.** He listens at your spot for 2.4 s. Holding your breath (4 s at most) has to cover that, so he doesn't stop to look at yours first.
     - **After the shot**, Jamie is lying where he stood (no blood: the cut does the work). The soldiers hold you back from him.
     - **The order at the end.** He drives away slowly, so the red tail lights are still on screen when the soldiers have gone and the floods are off.

## Out of scope

- Chapter 2 onwards.
- Soldier AI.
- Hordes.
- The player's pistol: data-ready only.
- Tash.
- Ch7's forced-cutscene effects.

## Open questions: settled

You said carry on, so these are my recommended picks. Any of them can change.

1. **Retry checkpoints**: yes, hidden ones (not save slots) before (c), (d) and (e). Dying reloads the last one.
2. **The megaphone** is Marsh's voice. It's `???` until he speaks in person at the checkpoint, when the caption renames to `{villain}`.
3. **The drawing**: the three of you, with mum in her work uniform. It can come back later.
4. **Hide-and-seek** runs one way: you hide, he seeks. It teaches hiding and holding your breath.
5. **The scratch**: control locks for about a second as Pryce comes through a gate you couldn't have checked. It can't be prevented, and it shouldn't feel like your fault.
6. **The chalk mark**: not for now.
