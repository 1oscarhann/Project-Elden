# Phase 3: Chapter 2 "alone"

> Status: **BUILT, waiting on a play-through.** 3.1 (the phone), 3.2 (hordes and skins), 3.3 (the countryside art), 3.4 (the level) and 3.5 (the script) are built. Built one step at a time,
> with a test and screenshots after each, like Phase 2. How each step turned
> out is in `PROGRESS.md`.

## Goal

From the `chapter two / alone` card to the `chapter three / {military}` card:
one continuous chapter of **10 to 15 minutes**, with no loading screens.

The brief says *"alone: survive, learn the world."* Jamie is gone and nobody
is with you. It's the quietest chapter in the game: almost no words, and
the stealth systems carry it.

## Decisions (yours, fixed)

- **Mum: you never find out.** Her phone rings out to the answerphone, with
  the same message every time, until your battery dies. Nothing else in the
  game answers the question.
- **The route: straight out of town.** You follow the floodlight truck's route
  out of town and into the countryside. That needs a new palette: mud,
  hedgerows, green-greys.

From the brief and the rules: hordes (groups that move together), no gun for
you, no soldier AI until ch3, and red as the only saturated colour.

## Beat sheet

**(a) Dawn at the checkpoint.**
- It opens where ch1 ended: the same place in grey first light. The floods are dead, the barriers are left behind, the truck's gone.
- Jamie is lying where he fell. You can **hold his hand one last time**: `e` on him, the hand-in-hand pose, the soft sound, no caption. You let go when you choose (`e` again, or walk away).
- **His drawing** is on the road beside him. You pick it up: the close-up again, in flat dawn light. It stays with you (`has_drawing`), so it can come back.
- You can't carry him. You leave him there.

**(b) The phone.** From here on, your phone works (3.1). See *The phone* below.
The first time, the game asks once, with nothing on screen but the phone in your
hand: the chapter's first beat ends with it ringing in your ear.

**(c) Out of town, at dawn.**
- The truck's tyre tracks lead off the end of the road. The line's stencils are on the walls: world text, not captions (rule 2).
- The last terraces, then a **petrol station**. Its shop and back office are the inside lane, and the office is a safe spot.
- **You sleep through the day** in the back office: a fade, and it's dusk. That keeps Night Shift's darkness and the stealth intact (see open question 1).

**(d) The bypass, at night.**
- The **evacuation jam**: a long line of abandoned cars, doors open, some headlights still on and dying. A burning car.
- **The first horde**: 6 to 8 zombies moving as one down the carriageway. Ways past:
  - the road, hiding behind and inside cars
  - the hard shoulder and under the bridge
  - over the embankment and along the fields behind the hedge (the back lane)
- **A car radio still playing the line's broadcast**, on a loop: `{villain}` again, the megaphone voice. *"if you are infected, stay where you are. help is coming. survivors, make your way to the nearest line checkpoint."* You know what that means now.
- **The crossroads' mark** (a circle with a cross through it), painted on a looted van, and a dead raider. It sets up ch4.

**(e) The countryside, at night.**
- Hedgerows, mud, fields, moonlight. The truck's tracks turn off up a farm track.
- **A farm**: the farmhouse in cross-section (kitchen, stairs, a hiding spot, a safe spot) and a barn (a ladder to the hayloft, a hiding spot).
- **A turned soldier of the line**: fatigues and the red armband. The line loses people too. Same brain as any zombie.

**(f) The hill.**
- The tracks climb a hill. From the top: **the line's camp** in the valley, fences and floodlights, and the floodlight truck parked inside.
- If your phone still has charge, you ring mum one last time and it dies partway through her message.
- Card: `chapter three / {military}`.

**Words.** Almost none. The only voices:
- **`you`**: to the answerphone, and maybe once to Jamie.
- **`mum`**: the answerphone, word for word the same every time.
- **`{villain}`**: the broadcast.

## The phone (3.1)

A player component, **`scenes/player/player_phone.gd` (`PlayerPhone`)**, and a new
rebindable action **`phone`** (default `q`, pad Y). It's switched on by the
flag `phone` (ch2's `"flags"` in chapters.json; the sandbox's too). Ch1's
scripted call stays as it is, but reads mum's voice from `phone:voicemail`.

- **A call.** Press `phone` and you lift it to your ear (a new `phone` pose), and it rings 3 times in your ear (the ch1 UK ringback).
  - Then **the answerphone**: `mum: hi, it's me. i'm probably on shift. leave a message.`, the same line by key every time (`phone:voicemail`).
  - At the beep you leave **your next message** from a list in data (`phone:messages`). Some entries are empty: you just hang up.
- **It's a risk.**
  - You stand still while it rings. Moving, or pressing `phone` again, hangs up.
  - **The screen lights your face**: a small cold light (`LightSense` counts it), so in the dark a zombie can see you.
  - **Speaking is noise**: a new `voice` kind, 90 px.
  - You can't call while hidden, climbing, grabbed or in a scene.
- **The battery** starts at **19%**. Each call costs **4%**, and it drains **1% every 90 s** with the screen off.
  - At 0, mid-call, mum's message **cuts off mid-word** (`phone:voicemail_cut`) and the screen goes black for good (flag `phone_dead`).
  - After that, `phone` still lifts the dead phone to your ear. Nothing happens. You put it away.
  - The battery is saved.
- **What you see.** No HUD. While the phone is up, a tiny pixel phone screen sits beside you: `mum`, the call timer, and a battery bar. It's 1x art from `tools/art`.
- A `phone` sequence step makes a scripted call (beat f), so it uses the same battery and the same cut-off.

## Systems (3.2 onwards)

### Hordes (3.2)
- **`scenes/zombie/horde.gd` (`Horde`)**: a node that owns 6 to 8 zombies.
  - **Calm**: they shamble along a route as one, a loose cluster with their own offsets, out of step, groaning in layers.
  - **One hears, all turn**: any member alerted (noise or sight) alerts the whole horde towards that point. Members then chase on their own (their own brains), and they regroup when it's over.
  - Readable silhouettes against lit backgrounds: the jam's dying headlights and the burning car are placed for it.
- **Zombie variants**: data-picked skins on the same body and brain (the layout's zombie entries name one):
  - `zombie_a` (as now)
  - `zombie_hivis` (a road worker's vest, desaturated)
  - `zombie_farm` (a wax jacket and wellies)
  - `zombie_line` (the line's fatigues and the red armband)
- Persisted like any zombie (a horde saves its members by persist_id).

### The countryside art (3.3), in `tools/art`
- **New palette ramps**: field green-grey, mud, hedgerow, wet tarmac (bypass), concrete (bridge), corrugated tin, the moon's cold rim.
- **Pieces**:
  - the bypass carriageway with barriers, an overpass bridge, the embankment, and hedgerows
  - fields, gates, a farm track, the farmhouse (exterior plus a cross-section layout JSON), the barn with its hayloft
  - the petrol station (canopy, pumps, the shop in cross-section)
  - the jam's cars (more `vehicles.py` bodies, doors open), a looted van with the crossroads mark, the line's stencils
- **Night by moonlight**: a cold moon light, car headlights (beams) with dying batteries, the burning car (a flickering fire Lamp), the farm's yard lamp, and the line's camp floods far off (a parallax layer).
- **Dawn** (beats a and c): a grey-blue CanvasModulate a little above night's, and a pale sky band. Still Night Shift dark.

### The level (3.4)
- **`tools/areas/out_of_town.py`**, which generates `areas/out_of_town/`. Streamed chunks, with three lanes as always. Roughly:

| Stretch | Street (y 0) | Back (y -1000) | Inside (y -2000) |
|---|---|---|---|
| the checkpoint (dawn) | the road, Jamie, the barriers | the gardens' end | none |
| edge of town (dawn) | the last terraces, stencils | an alley | the petrol station shop and office (safe spot) |
| the bypass (night) | the jam, the horde, the radio | the embankment and fields behind the hedge | none (the path under the bridge is part of the street lane) |
| the countryside (night) | the lane, hedgerows, the farm track | fields | the farmhouse and barn |
| the hill (night) | the climb, the view | none | none |

- Hidden retry checkpoints: after (a), before the jam, before the farm, before the hill.
- Autosave at chapter start.

### The script (3.5)
- `data/dialogue/ch02_alone.json` (the broadcast, your few lines), and `data/dialogue/phone.json` (the voicemail, its cut-off, your messages).
- `data/sequences/ch02/`: `dawn` (the chapter's opening: the hand, the drawing, the first call), `sleep` (the day passes at the petrol station), `hill` (the camp, the last call, the card).
- **Chapter flow**: ch1's ending goes `"to": "next"`, so the `hold my hand` card runs straight into the ch2 card, like a cold open (open question 9).
- **`tests/alone.tscn`**: chapter two at 4x with real inputs where you play, and screenshots per beat.

## Build steps (one at a time, test and screenshots after each)

1. **3.1 The phone.** The component, the action and rebinding, the battery, the voicemail and cut-off, the screen light, the `voice` noise, the pixel phone screen, saves, and the `phone` step.
   - Test: in the sandbox (the smoke test), call, hang up, get seen by the screen's light in the dark, run the battery flat, and lift the dead phone.
2. **3.2 Hordes and variants.**
   - Test: a horde shambles as one, one noise turns them all, they chase on their own, and they regroup.
3. **3.3 The countryside art.**
   - Test: screenshots of each piece, lit, at dawn and at night.
4. **3.4 The level.**
   - Test: walk it end to end with the scenes off (like `walk.tscn`).
5. **3.5 The script.** Dialogue, sequences, the chapter flow, and `tests/alone.tscn`.

## Out of scope

- Soldier AI (ch3), the camp's inside, and the line's intel.
- The crossroads as people (ch4). Only their mark and a body here.
- Scavenging for Rook's supplies (ch4).
- Tash, the pistol, and ch7's effects.

## Open questions: my picks (say if you want any changed)

1. **Daylight**: there isn't any. Dawn at the start, then you sleep through the day at the petrol station and wake at dusk. Real daylight would break Night Shift's look and make stealth pointless (everything lit).
2. **The battery**: 19%, 4% a call, 1% per 90 s. That's about 4 calls if you spend it fast, fewer if you wait. When it's gone, it's gone.
3. **The phone screen lights your face**: yes. Grief has a cost, so you have to pick your moment.
4. **The last hand-hold**: player input, no caption, no prompt text. It's the title.
5. **The drawing**: you take it (`has_drawing`). Nothing uses it yet.
6. **Hordes**: 6 to 8, calm as one, alerted as one, chasing on their own, regrouping after.
7. **The broadcast is Marsh's voice** (`{villain}`, since you know his name now). It loops: the same words, like the answerphone.
8. **A turned soldier of the line**: yes.
9. **Chapter flow**: ch1's `hold my hand` card goes straight into the ch2 card. A cold open, no trip back to the title screen.
10. **The end of ch2 is the line's camp** from the hill, and ch3 starts there.
