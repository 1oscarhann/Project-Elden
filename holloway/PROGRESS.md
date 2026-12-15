# hold my hand: progress

(Working folder `holloway/`, the old title. The game is **hold my hand**.)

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
- [x] Chapter 1 title card (black, white pixel text) → autosave → prologue captions from JSON, including the `???` → villain rename (now `marsh`).
- [x] Save/load:
  - Auto at chapter start, manual at safe spots (not while hunted).
  - Restores area, player, pickups, zombies, dropped items, flags and renames.
- [x] Smoke test (`tests/smoke.tscn`), screenshots in `docs/screens/`. Now 44/44 (the art pass and the names checks).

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

### Decisions since the original brief (latest steer)
Already done before this steer, so skipped: the Mae removal and `you` captions,
Jamie's warm yellow, the whole Hazel Road art pass (point 4), and the guns
rules in `CLAUDE.md` (point 3, as rules; the code comes in Phase 2.3).

**Names.** Every proper name is in `data/names.json`, keyed by role.
- Dialogue, speakers and chapter titles write `{villain}`, `{military}` and so on; `Names.fill()` puts the name in.
- The title screen, the window title and the title cards read from it.

| Role | Name |
|---|---|
| game (always lowercase) | **hold my hand** |
| tagline | *it's only a scratch.* |
| villain | **commander marsh** (was Holloway); captioned `marsh` |
| military | **the line** (was the Cordon) |
| raiders | **the crossroads** (was the Free Roads), led by **rook** |
| fenced town | **harrowfield** |
| protagonist | unnamed: `you` |

- `project.godot` `config/name`, the export product name, the title screen (title plus a dull red tagline), README, PROGRESS, CLAUDE.md and the docs are all renamed.
- Folders and files are not renamed (`holloway/`, `user://` dir `holloway`, `build/holloway.exe`).

**Phase 2 = the real prologue, ch1 "jamie"** (10 to 15 min). Full spec: `docs/phases/phase02_jamie.md`.
- **Jamie (9):**
  - Your little brother: cheeky, chatty, scared but hiding it.
  - His own small sprite with an oversized hoodie. Warm yellow captions.
- **The companion:**
  - He follows, catches up or teleports if stuck, hides when you hide, and goes quiet when you sneak.
  - Zombies ignore him outside scripted moments.
  - **Hold hand** (`e`): right behind you, no sprint.
  - Because it's the game's title, it has to feel good: its own hand-in-hand sprite pose for both of you, and a soft sound on take and let go.
- **Beats:**
  - (a) Inside No. 14 at night: mum on a night shift not answering, his drawing, his bad megaphone impression, and the hide-and-seek he starts, which teaches hiding.
  - (b) The line's megaphone announces evacuation at the end of the road.
  - (c) Sneaking down Hazel Road together; Jamie suggests a bottle for Mr Pryce; one back-garden detour.
  - (d) Scripted: Pryce lunges, Jamie shoves you clear and is scratched. `jamie: i'm fine. it's nothing.`
  - (e) The floodlit checkpoint: a soldier finds the scratch, and Commander Marsh walks over.
    - `jamie: i'm fine, i promise, don't.` is a **named line** (`ch01_jamie:last_line`), reused later.
    - The player can't stop it. Marsh shoots him: a hard cut to black, one gunshot.
    - Soldiers hold you back as he drives off.
  - (f) You alone on the empty road, the truck lights fading, then the title card **`hold my hand`**, white lowercase on black.
- **Marsh's close-up**: a 1x pixel drawing with banded light, Night Shift ending style.
- **Guns:**
  - The player has none for most of the game: melee, sneak and throw.
  - Guns belong to the line and the crossroads, and they're **very** loud: radius 900, 80% into other lanes.
  - One pistol with one bullet comes later. The ammo data and HUD are designed for it now: `rounds` per weapon, no reserve, cartridges shown only while aiming.

**Open questions, settled with my recommended picks** (you said carry on; say if you want any changed):
1. Hidden retry checkpoints before (c), (d) and (e). Dying reloads the last one.
2. The megaphone voice is Marsh's. It stays `???` until he speaks in person at the checkpoint. Phase 1's TV rename is gone.
3. The drawing: the three of you, with mum in her work uniform.
4. Hide-and-seek runs one way: you hide, he seeks. It teaches hiding and holding your breath.
5. The scratch: control locks for about a second as Pryce comes through a gate you couldn't have checked.
6. No chalk mark for now.

### Known limits (fine for now, noted for later)
- A zombie that's saved while its chunk is unloaded only reappears once that chunk streams in.
- `tools/build_area.py` overwrites `areas/hazel_road/*.tscn`: edit the generator, not the scenes.
- One zombie archetype (`zombie_a`), and no hordes yet. Noise already uses radii, so hordes can listen to the same signal.

## Phase 4: Chapter 3 "the line". IN PROGRESS

Full spec: `docs/phases/phase04_the_line.md`. You said to build it while three
critic agents go through chapters one and two.

The chapter: down the hill into the line's camp, watch the gate do to a
stranger what it did to Jamie, get in under the wire, and find out where
{villain} went ({town}) and what the line's orders are. Your way in lets the
dead in, and that's your cover out. Outside the back fence, the crossroads
find you.

**My picks** (spec, "Open questions"; say if you want any changed):
- Caught = shot dead, one bullet, with a shout-and-aim beat to break line of sight.
- A soldier who watched you hide finds you.
- The soldiers shoot the dead they see, and their gunfire pulls more.
- {villain} is never seen in ch3.
- The gate scene: a bitten man, shot behind the trucks.
- The breach is your fault.
- The crossroads catch you at the end.
- Intel is talk and paper only.
- No dialogue choices.

- [x] **4.1 Soldier AI.** `scenes/soldier/`: `Soldier` (a `Human` body), `SoldierSenses`, `SoldierBrain`, `SoldierBarks`, `CampAlarm`, `Searchlight`.
  - **States:** patrol (his route: stops at each end and looks back), post (looks behind him now and then), suspicious (`who's there?`, torch on it, then he goes to look), search (torch sweeping, three looks, then gives up: `nothing.`), alert (shout, alarm, 0.9 s aim, one shot), return, engage (shoots the dead he sees: further if they're lit).
  - **Sight:** 60 px in the dark to 320 px lit, by `Player.visibility`. Awareness half full = suspicious, full = seen.
  - **The torch** is a light clamped under his rifle (a beam `Lamp`, the cheap-torch texture), so it lights what he points at, for him and for the dead. The sprite holds the rifle at the ready (new `ready_idle/walk/run` and `fire` rows on the soldier sheets).
  - **Getting shot** is a hard cut to black, one gunshot over it, then `they didn't ask.` and the last save (`Player.kill`).
  - **He finds you only if he was looking at you** as you got into the spot (stricter than the dead).
  - **The alarm** (`CampAlarm`, group `alarm`): a synthesised siren that's noise too (the dead come to it), every floodlight on, every soldier running to the spot. It calms after `calm_time` (25 s) with nothing new.
  - **The searchlight** sweeps a stretch of ground. The moment it's on you it slows (the sentry isn't sure: your tell), and 0.6 s in it is the alarm. It stays on you in the open and goes back to sweeping 2 s after you're gone.
  - **Barks:** `data/dialogue/soldier.json`, captioned only near you, one at a time.
  - **Saves:** a gun on you, or the alarm going, counts as danger (no checkpoint saves). Soldiers, the alarm and searchlights save their state (mid-aim saves as a search).
  - **Debug:** F8 spawns a patrolling soldier ahead of you; F3 shows each soldier's state, awareness, sight and route, the searchlights' sweep, and the alarm.
  - `tests/line.tscn`: 43 checks, in the sandbox with everything spawned at runtime.
- [ ] **4.2 The camp art.**
- [ ] **4.3 The level: `areas/the_camp`.**
- [ ] **4.4 Intel: documents and overheard talk.**
- [ ] **4.5 The script.**

## Art and camera pass, after your ch1-ch2 review. DONE

The side-by-sides are in the README and `docs/screens/artpass/`.

- [x] **Camera zoom.** Whole numbers only, and it cuts (never eases), so the pixels stay square.
  - `CinematicCamera.set_scene_zoom()` / `zoom_level()`: a scene's zoom wins, then the zone's, else 1x. `release_focus()` resets it.
  - The `camera` step takes `"zoom"`.
  - `CameraZone.zoom`; `HouseSection.zoom` (it centres its zone on the inside box).
  - Out of town's `SECTIONS` carry `"zoom": 2`.
- [x] **The checkpoint in close** (`ch01/checkpoint`): 4x from `marsh: let me see.`, 5x on Jamie for `i'm fine, i promise, don't.`, 1x again under the black.
- [x] **Jamie's sprite.** `JAMIE_HOODIE` is a muted mustard. `humans._kid_head`: a rounder head, a tall dark eye, a cheek, a button nose, a fringe, and a wider face opening when the hood's up. Only his sheets changed.
- [x] **Dawn.**
  - `TimeOfDay.DARKNESS` dawn is (0.64, 0.68, 0.77).
  - The `Moonlight` dawn phase is weak, grey and high.
  - The post FX shader has `haze` / `haze_color`, and `post_fx.gd` has `set_phase` (called by TimeOfDay; night again when its area leaves).
  - The dawn sky gets a new ramp (`P.DAWN_OPEN`) with a wide pale band, and `FAR_DAWN` is hazed. The backing behind the dawn sky is lighter.
- [x] **The camp** (`country._camp`): a plan in perspective (x = VPX + X/z, y = HY + K/z), drawn far to near: fences, tents, portacabins, trucks, masts with cones, watchtowers with searchlights, the gate. Over it: a glow, lit mud and puddles.
- [x] **The bridge** (`country.overpass`): 224x170, not 320x240.
  - Dark, stained concrete, with graffiti (`_throwup`, `_tag`; one old red tag), and pitch black under it.
  - The layout follows: piers at +6..32 and +192..218 (the pier hides at +19 and +205), BankRoad3 from +224, and the stencil on the beam.
  - The out_of_town test presses into the pier at 4519.
- [x] **The country test** shoots the insides at 2x, as the game does now, with the inside lane's post FX and the dawn haze.

## Phase 3: Chapter 2 "alone". ALL FIVE STEPS BUILT (waiting on your play-through)

Full spec: `docs/phases/phase03_alone.md`. Steps: 3.1 the phone, 3.2 hordes and
variants, 3.3 the countryside art, 3.4 the level, 3.5 the script.

**Your decisions:**
- **Mum: you never find out.** Her phone rings out to the answerphone, the same message every time, until your battery dies.
- **The route: straight out of town**, after the floodlight truck, into the countryside (mud, hedgerows, green-greys).

**My picks** (spec, "Open questions"; say if you want any changed):
- No daylight: dawn, sleep through the day at a petrol station, then night.
- The battery: 19%, 4% a call, 1% per 90 s.
- The screen lights your face.
- The last hand-hold: player input, no caption.
- You take his drawing.
- Hordes of 6 to 8.
- The broadcast is Marsh.
- A turned soldier of the line.
- The ch1 card runs straight into ch2.
- Ch2 ends at the line's camp.

- [x] **3.1 Your phone.**
  - **`scenes/player/player_phone.gd` (`PlayerPhone`)**, a new player component, and a rebindable action **`phone`** (`q`, pad Y).
    - On from chapter two: the flag `phone`, set by a chapter's new `"flags"` list in `chapters.json`, or the `phone` step.
    - The sandbox has it on, so you can try it now.
  - **A call**: you look at the screen (`phone_look`), then put it to your ear (`phone`; crouched versions too).
    - Three rings in your ear, then **mum's answerphone**, word for word every time. `phone:voicemail` in the new `data/dialogue/phone.json` is now the only copy of her voice: ch1's scripted call reads it too.
    - At the beep you leave **your next message** (`msg1`, `msg2`...). Some are empty, so you just hang up.
  - **The cost**:
    - You stand still while it's up. Moving, changing stance, `phone` again, or reaching for anything else hangs up, and her words go with it (`CaptionManager.drop`).
    - **The screen lights your face.** It's a light source: in the dark you go from 0.18 lit to 0.50, so a zombie that couldn't see you at 86 px now can.
    - **Talking is noise**: a new `voice` kind, 90 px.
  - **The battery**: 19%. Lifting costs 1%, getting through 3%, and it drains 1% per 90 s in your pocket, never below 3.5%, so the last of it always goes on a call.
    - The call it can't pay for: `mum: hi, it's me. i'm prob`, and the screen goes black for good (`phone_dead`).
    - After that, `phone` lifts a dead phone. You look at the black glass, and put it away.
    - It's saved with the player.
  - **On screen**: a little pixel handset slides up in the bottom-right corner, only while it's up. It shows `mum`, `calling...` then the call timer, and the battery.
    - The battery is red from the start (under 20%), and so is the end-call button: red stays the only saturated colour.
    - Under the post FX, so it's grainy like everything else.
  - **The `phone` step**: a scripted call on the same battery (`"last": true` kills it), or `"on": true`.
  - Smoke test: 108 checks (20 for the phone).
- [x] **3.2 Hordes and zombie skins.**
  - **`scenes/zombie/horde.gd` (`Horde`)**, the layout's new `HORDES` table: `(id, x, y, from_x, to_x, skins, spread)`, one member per skin, under the area's `Hordes/`.
    - **Calm**: a loose pack round an anchor that walks the route end to end. Each member keeps to its own place in it (`Zombie.drift_x`) at its own pace, with the odd stop to sway, so they're out of step. The anchor waits for stragglers.
    - **One hears, all turn**: any member stirred (alerted, searching, chasing, hit) stirs the rest. A noise or a glimpse sends them to look (`alert`); a chase or a hit sends them at a run (`rush_to`). From there each hunts with its own brain.
    - **Regroup**: once they've all given up, the anchor moves to where they are and they form up.
    - **It owns its members, not the chunks.** A member only exists while the ground under it is loaded: spawned as the horde's child, freed when that ground streams out, its record (where, hp, dead) kept by the horde and saved with it. So a pack that wanders out of the chunk it started in comes back where it is, which sidesteps Phase 1's known limit for them.
    - The anchor only moves while some of them are around, so a horde is where the level put it when you arrive.
  - **Zombie skins** (`Zombie.skin`, and an optional 5th column in a layout's `ZOMBIES`): same rig, same anims, same brain.
    - `zombie_hivis`: a road worker, the hi-vis gone pale, reflective tape across the chest.
    - `zombie_farm`: a wax jacket with a cord collar, wellies, grey hair.
    - `zombie_line`: one of the line's own, fatigues and the red armband, the helmet gone.
  - `ZombieBrain.state_changed` (the horde listens).
  - Debug: **F6** raises a test horde of six ahead of you, and **F3** shows each horde's anchor, calm or stirred.
  - Smoke test: 125 checks (17 for the horde). Sandbox and Hazel Road regenerate byte for byte.
- [x] **3.3 The countryside art.**
  - **New art modules** in `tools/art` (`python3 tools/gen_art.py country|jam|petrol|farm`), plus ramps in `palette.py`: verge, stubble, plough, wet tarmac, concrete, tin, hay, render, creosote, the moon's rim, the dawn sky, the far hills by night and dawn.
    - `country`: the bypass, a lane, the farm track and yard, the field-edge path; the embankment (one with a worn path up to a hedge gap); hedgerows (one with a gateway); an oak and a dead ash for the hedge line; a field gate; crash barrier; the bypass bridge; a road sign (arrows only, a red bar over the closed turn); the hill crest (thorn, trig point); the field beyond the hedge; skies by night and dawn; the moon; the far hills (pylons, a mast with its red light); the line's camp glowing on the horizon; the valley with the camp in it, night and dawn.
    - `jam`: five car bodies (estate, hatch with the tailgate up and a case spilling, MPV with the sliding door open and a child seat, saloon, van with its back door swung out and **the crossroads' mark**) and a burnt-out one, each with a `.json` of anchors (lights, the open door, its shadow, the mark, the fire). The fire and smoke (8 frames each), what fell out of the cars, tyre tracks, and **the line's stencils**: `EVAC >`, `STAY INDOORS`, `CHECKPOINT 3 MI >`, `CLEARED 14/10`, a search mark, `DO NOT APPROACH`. Orders and marks only, never a name.
    - `petrol`: the shop, the canopy, the pumps, the price sign, the forecourt, and **the shop cut open** (`interior/petrol`: the counter to hide behind, the office, the store cupboard, a safe spot).
    - `farm`: the farmhouse, the barn, bales, a trough, the yard lamp. **The farmhouse cut open** (stairs, hide under them or in the wardrobe, the oil lamp left burning, a soldier's coat with a red armband over a chair upstairs, a safe spot) and **the barn** (a ladder to the hayloft, hide in the hay up there or down below, a green tractor; no safe spot).
    - `humans`: `raider_a`, a dead crossroads raider (hood, coat, jeans). `foreground`: a fenced verge with cow parsley, and a hedge with brambles, both for the camera to look past.
  - **New lights:**
    - `Lamp` flickers: `fire` (ragged, with flares) and `dying` (a flat battery: it dims, goes brown, stutters, and gives out for good after `life` seconds; `died`). A dying lamp counts for less and less in LightSense.
    - **`JamCar`** (`scenes/world/jam_car.gd`): a jam car from its art and anchors. Its body throws a shadow, and its headlights are `off`, `on` or `dying` (a beam, a glow, the lens, a red tail). The burnt one carries a `Fire`.
    - **`Fire`**: the flames (unshaded) and smoke, a fire Lamp high enough to light faces, and a warm patch on the ground. Standing by one you're lit (0.68).
    - **`YardLamp`**: a cold mercury lamp and its pool, like a streetlight's but white.
    - **`Moonlight`**: a cold DirectionalLight2D from the upper left, `night` or `dawn`, outside only (it fades out when the camera's in a cross-section). Distant scenery uses light mask `Moonlight.DISTANT`: the moon lights it, a near lamp doesn't.
    - `HouseSection` lights `dawn` (grey window light) and `yard` (the yard lamp through the barn door), both coming in from high up (a light kind can now give its height). The town's kinds are unchanged. `HidingSpot` kinds `counter`, `hay` (room for two) and `bales`.
  - **Dawn**: the darkness goes from (0.42, 0.44, 0.55) to (0.56, 0.6, 0.7), the moon goes greyer, the sky gets its pale band, and every battery's flat.
  - **`tests/country.tscn`**: 18 checks, and 19 shots (`docs/screens/70` to `89`). Smoke 125, walk 42, prologue 47 still pass; the town's art regenerates byte for byte.
- [x] **3.4 The level: `areas/out_of_town`** (layout `tools/areas/out_of_town.py`, 13 chunks, about 9.5k px). Chapter two's area in `chapters.json`.
  - **The route, west to east:**
    - (a) **The checkpoint at dawn**: Hazel Road's east end, the dead floods, the barriers pushed aside, Jamie where he fell, the truck's tracks heading east.
    - (b) **The edge of town**: the last terraces (the line's paint between the floors: STAY INDOORS, a search mark, CLEARED), and the alley behind them, over four fences.
    - (c) **The petrol station**: the shop is cut open on the inside lane (the counter, the office, the safe spot). The line's barrier shuts the slip road (`you: too high.`). The store's back door won't open until you've slept (`you: not yet. i need to sleep.`, the flag `dusk`).
    - (d) **The bypass at night**: out of the back door into the field along the foot of the embankment. Two worn paths go up it. Up top: the jam of ten cars, a horde of seven, the burning car, the radio car, the looted van and a dead raider. Three ways past: along the road (behind cars, or in one: 5 have an open door), the hard shoulder under the bridge (two piers to press into), or down in the field and up the far path.
    - (e) **The countryside**: the lane between hedgerows, the tracks turning up the farm track, the farmhouse and the barn (both cut open; front doors to the yard, back doors to the field), a turned soldier of the line in the yard. Field gates either side give a way round.
    - (f) **The hill**: the hedges end, the far hills and the camp's glow fade, and the valley opens with the line's camp in it.
  - **Hidden checkpoints**: after the checkpoint (both lanes), outside the back door before the jam, before the farm, before the hill. The chapter's autosave is still the chapter start.
  - **`build_area.py` is generic now.** The town tables are optional (an area without houses just leaves them out), and new tables do the rest:
    - `SCENERY` (any art, one-off or tiled over a span, with `z`, `mask`, `flip`, `frames`), `FLOORS`, `WALLS`, `DOORS` (generic `LaneDoor` pairs), `HIDES`, `LEDGES`, `LAMPS`, `YARD_LAMPS`, `FIRES`, `JAM` (cars, each with its hide made for it: behind it, or in through the open door), `SECTIONS` (any cross-section), `BLOCKS`, `CAMERAS`.
    - `TIME` (dawn/night by a flag), `BACKDROP` (sky layers by phase and by x range) and `FOREGROUND` (strips that change along the route).
    - Sandbox and Hazel Road regenerate byte for byte.
    - **Depth bands**: chunks are added in load order, so a piece that runs on into the next chunk got painted over by that chunk's pieces at the same z (the petrol canopy vanished behind the next chunk's field). Out of town's scenery uses z bands: -8 distance, -7 trees, -6 grounds/banks/hedges, -5 buildings, -4 the bridge and tyre tracks, -3 props, -2 paint and litter.
    - **Two siblings with one name** now stop the build (Godot silently keeps only one: the farmhouse's outside lost to its own cross-section, both named `Farmhouse`).
  - **New runtime pieces:**
    - **`TimeOfDay`** (`scenes/world/time_of_day.gd`): dawn until a flag (`dusk`), then night. It sets the darkness and the moon, tweening over 2 s when the flag goes. Debug: **F7** flips it.
    - **`BackdropLayer`** (`scenes/world/backdrop_layer.gd`): a Parallax2D that shows for one phase (`night`/`dawn`/`any`) and over an x range, fading at the edges. The skies, the far hills, the town's skyline (until you're out of it), the camp's glow from the bypass, the valley from the hill.
    - `JamCar.lights_flag`: dying headlights come on at dusk (a battery doesn't run down while you sleep). Jam cars save their battery.
    - `HouseSection.back_flag` / `back_locked_line`: the back door stays shut, with a line, until a flag.
    - `HidingSpot` kinds `in_car` (in through the open door, down in the footwell) and `pier` (flat to a bridge pier in the black).
    - Art: `petrol/rear`, the back of the shop from the field (barred window, the steel back door, a bin).
    - Actors: `jamie_body` and `raider_body` (a `Human` in the `dead` pose).
  - Debug: **F4** on the title screen starts chapter two.
  - **Fixed after 3.4: new game was stuck at "sure? it starts over"** (when there was a save). The question sat in the menu's value column, and a row with a value is a setting, so pressing it again only "adjusted" it. Menus now have `note`s (words beside an item that don't make it a setting): the title's question and the pause menu's "saved" / "only at a safe spot". `tests/title.tscn` (4 checks: keyboard and mouse).
  - **`tests/out_of_town.tscn`**: 56 checks. It walks the whole level, scenes off, through every route (the alley's fences, the station, the field, up onto the jam, inside a car, a pier, down and up the far path, the field gates, through the farmhouse and the barn, up the hill), then dies at the top and comes back at the hill checkpoint. 14 shots (`docs/screens/90` to `103`).
- [x] **3.5 The script.** Chapter two plays from its card to the next one.
  - **The flow**: chapter one's ending goes `"to": "next"`, so the `hold my hand` card runs straight into `chapter two / alone` (a cold open). Chapter two opens with `ch02/dawn`, and its last scene ends on `chapter three / the line` and the title screen (the `end` step shows a next chapter's card even when it has no level yet; the save stays at the hill).
  - **The beats** (`data/sequences/ch02/`, `data/dialogue/ch02_alone.json`):
    - `dawn`: you're still kneeling by him in the grey first light, then you get up.
    - **His hand** (`LastHand`, not a scene): `e` by him and you walk the last step, kneel at his side and hold it (the `kneel_hold` pose, `hand_take`, no caption). Any button or move lets go (`hand_let`). Sets `held_his_hand`; you can hold it again.
    - `drawing`: on the road by his head (a `UseSpot` with the `props/drawing` art, gone once taken). Chapter one's close-up again, in flat grey dawn light. Sets `has_drawing`.
    - `first_call`: walking out of the checkpoint (either lane), you stop and the game asks once: the phone comes out in your hand (`PlayerPhone.offer()`: mum on the screen, a pale call button, nothing spent). `q` rings her (her answerphone, your first message); moving puts it away. Sets `rang_mum` if you rang.
    - `sleep`: the office floor by the safe spot (a `UseSpot`, until `dusk`). You sit against the wall, it fades to black, `dusk`, it fades back, a hidden checkpoint.
    - **The radio** (`RadioBroadcast`, not a scene): the radio car's static carries; within 150 px in the same lane the broadcast comes through as captions, on a loop with a gap. Walk away and it stops mid-line. It never talks over a scene, your phone or other captions. `{villain}`: "this is {military}. if you are infected, stay where you are. help is coming. survivors: make your way to the nearest checkpoint. you will be looked after."
    - `hill`: the top, the camera on the valley, the last call if your phone has charge (`"unless": "phone_dead"`), the fade, the card.
  - **New pieces:**
    - `scenes/world/last_hand.gd` (`LastHand`), `use_spot.gd` (`UseSpot`), `radio.gd` (`RadioBroadcast`); layout tables `HANDS`, `USES` (with optional `art`), `RADIOS`.
    - Sequence steps can say `"if": "<flag>"` / `"unless": "<flag>"`. The `closeup` step takes `"color"` / `"ambient"`. The `phone` step takes `"offer": true`.
    - `CaptionManager.drop(dialogue, key)` drops one sequence (the radio's) and leaves the rest.
    - `HouseSection`'s `dawn` window lights turn to moonlight at night (`set_daylight`, driven by `TimeOfDay`).
    - Sounds: `radio` (static) and `radio_voice` (a man talking through a car's door speaker), synthesised.
    - The phone offer ignores a direction you were already holding until you let go of it.
  - **`tests/alone.tscn`**: 45 checks, 12 shots (`docs/screens/110` to `121`). The prologue test now follows chapter one's ending into chapter two's card and level (48 checks).

## Phase 2: Chapter 1 "jamie", the real prologue. DONE (you moved on to Phase 3)
See `docs/phases/phase02_jamie.md` and the decisions above.

- [x] 2.1 Jamie: sprite, human base, the companion modes including hold hand, `HidingSpot.capacity`, zombies ignoring him
  - **Art** (`tools/art/humans.py`): the shared rig at size 0.72, scaled about the feet with the head kept big.
    - A mustard hoodie three sizes too big: long hem, sleeves over his hands, cuffs flapping on the walk.
    - Two sheets: `jamie` (hood down, indoors) and `jamie_hood` (hood up, outside), swapped automatically by lane.
    - Anims: idle, walk, run, crouch, crouch_walk, huddle, climb, mantle, hurt, hold_idle, hold_walk, shove, flinch, hide_arm, look_up, show (his drawing), draw (on the floor).
    - You get hold_idle, hold_walk, reach_out (held back) and kneel. The two hold poses put both hands on the same pixel when he's `hold_gap` (15) px behind you.
  - **`Human`** (`scenes/human/human.gd`): a body other things drive (move_to, drive, place, hold_anim). Collision layer 0, so nothing bumps into it. Footsteps go through NoiseManager.
  - **`Companion`**, Jamie's brain:
    - FOLLOW: about 26 px behind you. Sneaks when you sneak and never runs while you do. Walks when you walk; runs (loud) when he's far behind.
    - HOLD (`e` on him): pinned 15 px behind, hands joined, you can't sprint. The hands part over fences and through doors and rejoin after. Soft `hand_take` / `hand_let` sounds (cloth, a pat, a small breath).
    - HIDE: in your spot if it holds two (car, doorway, cupboard, under the stairs, sofa, bus stop), else the nearest free spot within 80 px, else huddled beside you.
    - CATCH UP: more than half a screen behind, or stuck for 1.5 s, and he's put back where you stood, just off screen, and runs in. Never popped in on screen (unless stuck there for 4 s).
    - SCRIPTED: `script_take()` / `script_release()` for sequences.
  - **He follows your route, not a navmesh.** Every door, fence, mantle, ladder, stairs or drop you take is a step (`Player.traversed`), and he takes it the same way when he gets there. (The spec said a shared LaneNav; this is simpler and can't get lost.)
  - Zombies never see him: their senses only look at the `player` group. A zombie staring right at him does nothing.
  - Saved with you: position, hand held, scratched.
  - Smoke test: 64 checks, plus screenshots 14 to 18.
- [x] 2.2 Sequences: SequencePlayer and its step set, including `cut` and `title_card`
  - `SequencePlayer` (a child of Main, group `sequences`) plays `data/sequences/<id>.json`.
    - A chapter can open with one (`"sequence"` in chapters.json), and a StoryTrigger can start one (`plays`).
  - One small script per step in `scripts/sequence/steps/`, each a static `run(seq, args)`. A new step is a new file.
  - The steps so far:
    - Captions and waiting: `say` (a key, or a named line `dialogue:key`), `wait`, `wait_flag`, `wait_caption`, `wait_near`.
    - Actors: `move`, `place`, `face`, `anim`.
    - Camera, control and effects: `camera` (focus / release / snap), `control`, `shake`, `sound`, `noise`, `flag`, `fade`.
    - Cuts and cards: `cut` (hard to black, a sound in the dark, steps run unseen, then back), `title_card` (can stay black).
    - Jamie and flow: `jamie` (take / release / hand / scratched), `together` (run steps at once), `end` (title screen or the next chapter).
  - Steps block unless `"wait": false`.
  - When a sequence ends it gives back control, the camera and Jamie (unless `"end": "keep"`).
  - You keep control unless a step takes it. Nothing saves while one plays.
  - Smoke test: 72 checks. `sandbox/demo` locks control, walks Jamie over to show his drawing, cuts to black, shows the card, then gives everything back.
- [x] 2.3 The line: soldiers and Marsh, `weapons.json`, gunshot noise, vehicles and floodlights, scripted fire
  - **Soldiers and Marsh** are `Human`s (scripted only; no soldier AI until ch3), drawn on the shared rig in `tools/art/humans.py`:
    - Soldiers (`soldier_a`, `soldier_b`: two faces): fatigues, webbing, a helmet, boots, the **red armband** on the near arm.
      - Anims: idle and walk (rifle low), run, aim, `restrain` (holding you from behind), `push` (in front, holding you back), `inspect` (bent to a child's height), point.
    - **Marsh**: a long greatcoat, black gloves, a peaked cap with a **red band**, grey at the temples, a lined face, a touch taller than everyone.
      - Anims: idle and walk with his hands behind his back, aim (one-handed, arm straight out), fire (the kick), lower.
      - His footsteps are their own sound (`marsh_step`, never varied), for ch7.
  - **Guns are data**: `data/weapons.json` (rifle, sidearm, pistol) and `Weapon` (`scripts/core/weapon.gd`).
    - A gun has `rounds` and `max_rounds` and **no reserve**. Your pistol, much later: `rounds: 1, max_rounds: 6`. Empty, it clicks.
    - `Weapon.fire()`: the gunshot noise, the sound and a muzzle flash (a blink of hard white light with shadows).
    - **`AmmoPips`**: only while aiming, tiny cartridges by the aim, one per round. Built and tested; nothing uses it until the pistol.
  - **The gunshot**: noise radius 900, and **80% carries into other lanes** (`NoiseManager.CROSS`; everything else 40%).
    - Zombies don't stop to listen: they **rush** at chase speed (`ZombieBrain.rush_to`), then look round. F3 shows "rush".
    - Sounds: `gunshot` (4 variants) and **`gunshot_jamie`, one fixed sound** (its own seed, a longer echo down the street), for beat (e) and ch7.
  - **Vehicles** (`scenes/vehicle/`, art in `tools/art/vehicles.py`): a boxy **patrol 4x4** and the **floodlight truck**.
    - Every anchor (wheels, headlight, tail light, floodlight) is in `art/line/<kind>.json`, so the scene knows no pixels.
    - Headlights are beam Lamps with shadows (and they count for stealth only in front). Tail lights are **red and unshaded**: the last colour in the dark.
    - The truck's mast floodlight: hard white light and a pool on the road.
    - Wheels turn, the body floats on its springs and shudders idling. A diesel loop, and the engine is a noise (380 px).
    - `drive_to` (brakes onto its mark), `drive_off`, `fade_lights`.
  - **Floodlight stand** (`scenes/world/floodlight.gd`): a tripod, a generator, hard white light, a wide pool.
  - **Spawning is data** (`data/actors.json`).
  - New steps: `spawn`, `despawn`, `vehicle`, `restrain`, `fire`.
  - Also new sounds: `engine`, `megaphone_on` (for 2.6), `dry_fire`.
  - Smoke test: 85 checks, screenshots 21 to 23. `sandbox/the_line` sets up a checkpoint, drives the truck up, walks Marsh over, holds you back, fires a warning shot, and drives off. Three test zombies listen: up the street and in the gardens they come running; one too far doesn't.
- [x] 2.4 Marsh's close-up: `portraits.py` and the banded-light scene
  - **`tools/art/portraits.py`**, adapted from Night Shift's `ending_paint.py`: a drawing is a height field (px of relief), a material per pixel and a few hand-placed pixels. The light isn't baked in.
    - Albedo is flat per material, darker in creases and lighter on ridges (cavity). Normals come from the relief; a specular map makes the cap's peak and his eyes glossy.
    - Standard library only, like the rest of `tools/art` (Night Shift's used numpy).
  - **Marsh**, head and shoulders, 200x232, looking straight at you. Eyes narrowed under heavy lids and shaded by the peak, a thin hard mouth turned down, deep lines from the nose, grey at the temples, a pale scar through his right eyebrow, the greatcoat's collar up. The only colour is the cap's red band.
  - **`scenes/closeup/closeup.gd`** (`Closeup`, a CanvasLayer under the post FX and the captions): the drawing at 1 texel = 1 px on black, lit by one cold floodlight through Night Shift's `light()` shader, with 4 flat bands and a hard highlight.
    - The light sits on a circle round him: `set_light(angle, height)`, or `sweep(from, to, time)`, and the bands walk across his face.
  - Step **`closeup`**: `{"do": "closeup", "of": "marsh", "light": [200, 320], "time": 2, "hold": 1}` cuts to it, sweeps the light, and cuts back (or `"stay": true`).
  - Smoke test: 88 checks (89 rendered: the lit side of his face flips with the light), screenshots 24 to 26 (light from the left, above, the right).
- [x] 2.5 The level: the sandbox split off, Hazel Road rebuilt for (a) to (f), checkpoints
  - **Areas are layouts now.**
    - `tools/build_area.py` is just the builder. Each area is a table of where things go, in `tools/areas/<name>.py`.
    - `python3 tools/build_area.py` builds them all; `build_area.py hazel_road` builds one.
  - **The sandbox** (`areas/sandbox/`): Phase 1's layout, number for number. The regenerated scenes match the old ones apart from resource ids and three node names.
    - A hidden chapter (`"hidden": true` in chapters.json, skipped by `first_id`/`next_id`), with Phase 1's lines moved to `data/dialogue/sandbox.json`.
    - The smoke test plays it (`SaveManager.new_game("sandbox")`).
    - Debug builds: F2 on the title screen plays it.
  - **Hazel Road rebuilt** for chapter one (5 chunks, 3840 px), west to east:
    - **No. 14** at the west end. You start inside with Jamie (a `jamie` spawn). Its hide-and-seek spots are the under-stairs cupboard and Jamie's wardrobe, one per floor. The back door stays shut (its garden isn't on the route).
    - **The street.** Mr Pryce wanders under the lamp at 640, between home and the ginnel. A bottle is outside the door and another in the kitchen; car (560), sofa and mattress hiding spots.
    - **The cordon.** The line's barrier across the road at No. 22, with a crashed car against it. Jump at it: `you: too high. and it'd rattle like mad.` / `jamie: the gardens. we can go through the gardens.`
    - **Ginnel A** (18/20) to the gardens: a fence, the shed roof, the wall, another fence.
    - **Ginnel B** (26/28): the gate back to the street past the cordon, where the scratch goes in 2.6.
    - **Nos. 28, 30 and 32** are new facades (and the house-number digits 3, 5, 7, 9).
    - **The evacuation point** past the end of the terrace (the area's `ACTORS`, standing there from the start, so the end of the road glows from far off):
      - two floodlight stands tipped in at the gap
      - the patrol 4x4 with its headlights down the road
      - two soldiers and Marsh
      - the truck facing down the road with its flood on
      - the barrier (the end of the road for you)
      - The camera sees past the barrier, where the truck will go.
  - **Area actors.** `Area.actor(name)`, and `SequencePlayer.actor()` falls back to it. 2.6's scenes drive the people standing there the same way as spawned ones.
  - **Hidden retry checkpoints** before (c) (the doorstep), (d) (the last garden) and (e) (back on the street past the gate):
    - `Checkpoint` nodes and a `checkpoint` step. `SaveManager.checkpoint(id)` saves to a third slot, `checkpoint`, once per id.
    - It waits while a sequence plays, something hunts you, or you're dead.
    - Dying loads the newest save, so you're back at the last one, Jamie and all (his state was already in saves).
  - **Fixes found by walking it:**
    - **Jamie stole the button.** He trails 8 to 40 px behind, so `e` at a door, a hiding spot or a bottle often took his hand instead. Interactables can now carry a `reach_bias`, and his hand has 40 px: anything else in reach wins.
    - **Jamie got teleported for keeping up.** "Stuck" meant the gap wasn't shrinking, so walking at your pace for 4 s counted. Now stuck means he isn't moving.
    - **Catch-up could drop him behind a fence.** It could pick a spot you stood on before a fence, and with his trail wiped he'd loop there. Now the places he can be caught up to start over at every door, fence or ledge you take.
    - **The soldiers fell through the world.** They're bodies standing far from where you start, before the street under them has streamed in. An area's actors now get a floor of their own (`Actors/ActorsFloor`).
  - `StoryTrigger.dialogue` defaults to the chapter's dialogue (it was hardwired to `ch01_jamie`).
  - **New test `tests/walk.tscn`** (41 checks, screenshots 30 to 41). It walks Hazel Road with real inputs:
    - out of the door, the bottle and the car past Pryce, the cordon
    - the gardens with Jamie on every step, the gate
    - the evacuation point
    - all three checkpoints, and a death back to the last one
  - Smoke test: still 88 checks (89 rendered), now in the sandbox.
  - Deferred to 2.6 (they're scenes, not level): the drawing (a 1x close-up drawing like Marsh's) and the phone (your mobile; it rings out, no prop).
- [x] 2.6 The script: all the dialogue and sequences, and `tests/prologue.tscn`
  - **All of chapter one's words** are in `data/dialogue/ch01_jamie.json`. The scenes are `data/sequences/ch01/`: `opening` (the chapter's own opening scene), `scratch` and `checkpoint` (started by triggers in the layout).
  - **(a) Inside No. 14** (`ch01/opening`):
    - You ring mum (the UK ringback in your ear, three rings) and get her answerphone: `mum: hi, it's me. i'm probably on shift. leave a message.` You leave one.
    - Jamie's drawing on the floor. You walk over (you have control), and he holds it up.
      - The drawing is a 1x close-up like Marsh's (`portraits.py`: crayon on folded paper): the three of you, mum in her blue work tunic with her lanyard, you holding his hand with one huge hand, the sun, and a red heart (the only red).
      - The light finds it from above-left, close in (the `closeup` step's new `"orbit"`, 160 px out instead of Marsh's 260), so it reaches Jamie on the far side. Only the bottom corner falls into the dark bands.
      - `"my hand's massive." / "hands are hard."`
    - His impression (a new `shout` pose, hands round his mouth): `this is {military}. stay in your homes. or else.` / `he doesn't say 'or else'.` / `he means it though.`
    - **Hide-and-seek** (the `seek` step, the hiding tutorial). You hide, he counts at the kitchen wall (a new `count` pose).
      - He checks the other spot first: up the real stairs to the cupboard, or down to the under-stairs.
      - Then he stops at yours and listens for 2.4 s. Breathe and he finds you (`you breathe like a dog. hold your breath this time.`).
      - Hold [sprint] the whole time and he gives up. It can't get stuck: after three goes he finds you for good, and a count you didn't hide for doesn't count.
  - **(b) The evacuation**: the megaphone (`???`) says to make for the end of Hazel Road. `jamie: that's him. that's the man. / he didn't say 'or else'.`
    - The doors open now (`HouseSection.exit_flag`: before this the front door and the cellar grate say `jamie: mum said don't open the door. not for anyone.`).
    - `jamie: can you hold my hand?` waits for you to take it yourself (the `wait_hand` step; `please?` if you don't).
  - **(c) Down Hazel Road**: `that's {neighbour}. he gave our ball back that time. ... throw something. like in films.` when you see Pryce. Then `they've shut the road.` at the cordon, and the floor-is-lava line in the gardens.
  - **(d) The scratch** (`ch01/scratch`, the gate at ginnel B):
    - The gate bangs, and Mr Pryce comes through at you. About a second you can't do anything about: Jamie barges in front of you and gets his arm raked.
    - You put Pryce down (two swings). Then `jamie: i'm fine. it's nothing.` / `it's just mud. i fell on the fence.`, his arm held where you can't see it, and his hand again.
    - Pryce's chunk has long unloaded by then: the `zombie` step brings the same Pryce (by persist_id) to the gate, and his stale copy goes. If you killed him on the street, a stranger comes through instead.
  - **(e) The checkpoint** (`ch01/checkpoint`):
    - They check you and wave you through, then him. `sir. this one's scratched.` / `it's from a fence.` / **`jamie: it's only a scratch.`** (the tagline, from him).
    - Marsh walks over on his own footsteps. `marsh: let me see.` renames the megaphone voice to {villain}. `how long ago?`
    - The close-up: he turns and the floodlight finds his face as he looks at you. `hold that one.` and the soldiers hold you back.
    - `ch01_jamie:last_line` (`i'm fine, i promise, don't.`), said by key. A hard cut to black and one gunshot (`gunshot_jamie`).
  - **(f) After**:
    - Back from black: he's lying where he stood, and they're holding you. Marsh gets in the truck and it pulls away.
    - They let go (you sink to your knees) and leave in the patrol. The floods go off.
    - You're alone in the dark, the truck's lights fading down the road, red tail lights last. Then the `hold my hand` title card on black, and the title screen.
  - **New steps:**
    - `seek`: hide-and-seek.
    - `zombie`: take one over (find it by persist_id, even unloaded, or spawn a stand-in), then place / walk / anim / hit / kill / release.
    - `call`: a method on an actor (the floods going off).
    - `wait_hand`: wait for you to take his hand.
  - **Engine changes:**
    - `Zombie.scripted` (brain off).
    - `ZombieBrain.alert()`.
    - `LaneDoor.opens_on_flag`.
    - `despawn` takes the area's standing actors too.
    - `SequenceStep.climb()` (a Human up or down stairs).
    - New speakers: `mum`, `soldier`, `commander` (name `{villain}`, the megaphone's colour).
    - New sounds: `phone_ring`, `phone_beep`.
    - Jamie gets `count`, `shout` and `dead`.
  - **Saves:**
    - A finished scene sets `done_<id>`. Load a save from before the opening finished (the chapter-start autosave) and the opening plays again.
    - Triggers wait while a scene plays.
    - Scenes never save. The checkpoints still land before (c), (d) and (e), and Jamie's scratch is in the save from (d) on.
  - **New test `tests/prologue.tscn`**: the whole prologue at 4x speed, with the physics stepped 4x as often so nothing tunnels.
    - Real inputs where you play: the walk to his drawing, hide-and-seek twice (once breathing, once holding it), taking his hand, the doors.
    - It skips Pryce's stretch and the first gardens (walk.tscn plays those), and screenshots every beat (50 to 69).
  - `tests/walk.tscn` now plays with scenes switched off (`SequencePlayer.disabled`). It checks the front door won't open before the evacuation, and that all six triggers are along the route.
