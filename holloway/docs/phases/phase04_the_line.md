# Phase 4: Chapter 3 "the line"

> Status: **IN PROGRESS.** Built one step at a time, with a test, screenshots
> and a zip after each, like Phases 2 and 3. How each step turned out is in
> `PROGRESS.md`.

## Goal

From the `chapter three / {military}` card to the `chapter four / {raiders}`
card: one continuous chapter of **10 to 15 minutes**, with no loading screens.

The brief says *"the line: intel; {villain} commands {town}, the biggest
fenced town."* Chapter two ended on the hill over the line's camp. Chapter
three goes down into it. You came to find him. He isn't there. What you get
instead is where he went, and what the line does to people like Jamie as a
matter of policy.

This is the chapter where the stealth stops being about the dead: **soldier
AI**, with torches, searchlights, an alarm, and guns that kill you in one shot.

## Beat sheet

**(a) Down the hill.**
- It opens where ch2 ended: the hill at night, the camp lit up in the valley below.
- The road down, the valley floor, the stream. The dead are drifting towards the camp's light: a few on the road, more at the wire.

**(b) The gate.**
- The road ends at the line's gate: floods, a barrier, a guard hut, and a queue of survivors. They did what the broadcast said.
- You watch from the dark ditch beside the road (a forced hide, then control).
- A soldier checks each of them, the way one checked Jamie. A man has a bandage on his hand, and under it a bite. They walk him behind the trucks. One shot. His daughter is taken inside.
- You can't walk up to the gate: `you: they'd know me.` (they held you while he did it).

**(c) The wire.**
- Along the outside of the fence: the perimeter track, lit through the chain-link. A sentry tower's searchlight sweeps the strip. The dead press on the fence, and the line shoots one now and then (gunshots carry 900 px).
- The back lane is the stream's bank below the track: dark, and the way to the **culvert**, where the stream goes under the fence. Its grate has already been prised off. The crossroads' mark is on the post: someone's been in before you.

**(d) Inside the camp.**
- Rows of tents, the mess tent, the sleeping tent, the command cabin, and the motor pool with **the floodlight truck**. His truck.
- Patrols with torches, a sentry on a post, two soldiers on a break by a brazier. Sneak, hide, distract, listen.
- **Intel**, three pieces:
  1. **Overheard** by the brazier: the commander left for `{town}` this morning. `he does them himself. kids too.`
  2. **In the command cabin** (a cross-section): the line's order on the wall: *all persons showing bites or scratches to be dealt with at the point of contact. no exceptions.* Then the map with `{town}` ringed, and the intake rule: *no entry to {town} without papers.* That sets up ch4's forged papers.
  3. **In the motor pool**: the drivers. The truck goes up to `{town}` with the supply run.

**(e) The breach.**
- Your way in lets the dead in. The culvert you came through brings them after you.
- When you come out of the command cabin with the order, the wire gives near the culvert: the siren, every flood on, soldiers running to the breach, gunfire, the dead in the rows.
- It's your fault, and it's your cover. Get out through the back.

**(f) Out.**
- The back fence has a cut in it, with the crossroads' mark on the post. Beyond it, the woods.
- A torch in your face: one of the crossroads, with a rifle. `???: easy. you came out of there.` / `{raider_leader}'ll want a word.`
- Card: `chapter four / {raiders}`.

**Words.**
- **The soldiers**: their barks (`who's there?`, `there! stop!`) and their talk.
- The gate scene, the raider at the end, and **`you`** a few times.
- **`{villain}` is never seen.** He's a name on paper and a voice in other people's mouths.

## Systems

### 4.1 Soldier AI (`scenes/soldier/`)

A soldier is a `Human` body, like Jamie, with a **`SoldierBrain`** and **`SoldierSenses`** instead of the companion brain.

- **Senses.**
  - **Sight** is like a zombie's, but further: 60 px in the dark, up to 320 px lit. It's scaled by how visible you are (`Player.visibility`: light, crouching, sprinting).
  - **The torch** is a cone light the soldier carries. It lights what it points at, so it counts in `LightSense`. If it lands on you, you're lit, and zombies see you better too.
  - **Hearing** is every `NoiseManager` noise.
  - **Awareness** fills while he sees you. Half full: he's suspicious. Full: he's seen you.
- **States:**
  - `PATROL`: walks a route (points from the layout), pauses, looks about.
  - `POST`: stands a post, and turns now and then.
  - `SUSPICIOUS`: a glimpse or a noise. He stops, turns the torch to it (`who's there?`), and goes to look.
  - `SEARCH`: at the last place he saw or heard you, he sweeps the torch and looks both ways. It runs out if there's nothing new.
  - `ALERT`: he's seen you. A shout (noise), he raises the alarm, he aims, and he fires if you're still in sight after the aim (0.9 s).
  - `RETURN`: back to his route or his post.
  - `ENGAGE`: a zombie in sight within 220 px: he shoots it. Every shot is a gunshot, so more of the dead come.
- **Getting caught is getting shot.** One shot kills: a hard cut to black, one gunshot, then the last checkpoint. The aim beat is your chance: break line of sight, or get into a hiding spot he didn't watch you get into.
- **Hiding.** Hidden and quiet, you're lost to him, like with a zombie. Unless he watched you hide: then he walks over, torches it, and that's it.
- **The alarm** (`CampAlarm`, group `alarm`): a siren, the floods to full, and every soldier in the area goes to `SEARCH` at the reported spot. It calms after a while with no sighting.
- **Searchlights** (`Searchlight`): a tower's beam sweeping a range of x. You're lit inside it, and the tower's sentry sees you: about 0.6 s in the beam and it's the alarm.
- **Barks** are in `data/dialogue/soldier.json`, keyed by state, captioned (speech, rule 2) and rate-limited.
- **Data**: the layout's `SOLDIERS` (route or post, torch, skin, facing) and `SEARCHLIGHTS` tables, and one `ALARM`.
- **Debug**: F8 spawns a patrolling soldier a little ahead of you. F3 shows his state, his awareness and his torch.
- **As built** (where it differs from the above):
  - The torch is a light clamped under his rifle, so where he points the rifle is where the light goes. It's on at night ("ready": rifle up at chest height, nearly level).
  - He finds your spot only if he was actually looking at you as you got in. Being half-noticed a moment before doesn't count (the dead are looser about this).
  - A searchlight slows down while it's half seen you (your tell). Otherwise a sweeping beam crosses you too fast ever to catch you.
  - An empty rifle is a 2.2 s reload for the AI. The no-reserve rule is for your gun, not theirs.
  - Barks: `data/dialogue/soldier.json`, keys suspicious, search, lost, alert, found, engage, alarm, searchlight.
- **Test** (`tests/line.tscn`): in the sandbox, with the soldiers spawned at runtime (the sandbox layout stays frozen):
  - a patrol walks its route
  - the torch lights you
  - a glimpse makes him suspicious and he searches; you hide and he loses you
  - he sees you and you're shot
  - he watches you hide and finds you
  - a bottle pulls him off his route
  - he shoots a zombie, and the gunshot pulls more
  - the searchlight raises the alarm, and it calms down again
  - saves keep his place and state

### 4.2 The camp art (`tools/art/camp.py`)

The line's camp from the inside, side-on. The palette is the line's: cold blue-grey metal, white floods, chain-link, mud. Red only on the armbands and the line's paint.

- **Fences and gates**: the double chain-link fence with razor wire, tiling. The gate: barrier, guard hut, floods.
- **Structures**:
  - a sentry tower with its searchlight
  - ridge tents; the mess tent and the sleeping tent cut open
  - portacabins, and **the command cabin** cut open: the map board, the desk, the radio, the order pinned up
- **Ground and props**: the motor pool (the floodlight truck as it is, a fuel bowser, a 4-tonner), sandbags, a generator, an oil-drum brazier, duckboards on mud, the line's signs (orders only, never a name).
- **The way in and out**: the stream and **the culvert** with its grate off; the woods beyond the back fence.
- **People**:
  - the soldiers' **torch** pose
  - the refugees: the man with the bandaged hand, his daughter, an old woman
  - one of the crossroads, with a rifle
- **Test**: a screenshot of each piece, lit, at night.

### 4.3 The level (`tools/areas/the_camp.py` → `areas/the_camp/`)

| Stretch | Street (y 0) | Back (y -1000) | Inside (y -2000) |
|---|---|---|---|
| the hill road | the road down, the dead | none | none |
| the gate | the queue, the floods, the barrier | the ditch along the road | none |
| the wire | the perimeter track, the tower's searchlight, the dead at the fence | the stream bank to the culvert | none |
| inside the camp | the main track between the tents, patrols, the brazier | behind the tents, inside the double fence | the sleeping tent, the mess tent, the command cabin |
| the motor pool | the truck, the bowser, the drivers | the generator yard | none |
| the back fence | the cut in the wire, the woods | none | none |

- **Hidden checkpoints**: the foot of the hill, through the culvert, the command cabin, and the back fence.
- Autosave at the chapter's start.
- **Test**: walk it end to end with the scenes off (like `walk.tscn`).

### 4.4 Intel

- **`Document`**: a paper you use (`e`). You get a close-up of it: 1x art, with the text from `data/documents/*.json` filled in by `Names.fill()`, so no name is ever written in. Reading it sets a flag.
- **`Overheard`**: a conversation that plays while you're in earshot and they don't know you're there. The captions only show up close, like the radio, and it stops if they're alerted.

### 4.5 The script

- **Dialogue**: `data/dialogue/ch03_line.json` and `soldier.json`.
- **Sequences** in `data/sequences/ch03/`:
  - `down`: the opening, the hill again
  - `gate`: the queue, the check, the shot
  - `breach`: the alarm
  - `out`: the crossroads and the card
- **Test**: `tests/the_line.tscn`, chapter three at 4x with real inputs where you play, and screenshots per beat.

## Build steps (one at a time; test, screenshots and a zip after each)

1. **4.1 Soldier AI**: the brain, the senses, the torch, the barks, getting shot, shooting the dead, the alarm, the searchlight, saves, F8, `tests/line.tscn`.
2. **4.2 The camp art.**
3. **4.3 The level.**
4. **4.4 Intel**: documents and overheard talk.
5. **4.5 The script**, and `tests/the_line.tscn`.

## Out of scope

- Rook and the crossroads' camp (ch4).
- `{town}` itself (ch7).
- Tash (ch5).
- The pistol.
- The dead hunting soldiers: they still only hunt you, but gunfire pulls them.

## Open questions: my picks (say if you want any changed)

1. **Caught = shot dead**, one bullet, like everything else in this game. There's always the aim beat (a shout, 0.9 s) to break line of sight.
2. **A soldier who watched you hide finds you.** The same rule as a zombie's, but with a torch and a gun.
3. **The soldiers shoot the dead they see**, and their gunfire pulls more. The dead still only hunt you.
4. **{villain} isn't in the camp.** You never see him in ch3: he's on paper and in other people's mouths.
5. **The gate scene**: a man with a bite, shot behind the trucks, and his daughter taken in. You watch and you can't stop it. It shows it's the line's policy, not one man's. (Too close to ch1? I think the echo is the point.)
6. **The breach is your fault**: the culvert you came in by lets the dead in. It's also how you get out.
7. **The ending**: the crossroads find you outside the back fence, and the card is `chapter four / {raiders}`.
8. **Intel is overheard talk and paper close-ups.** There's no journal and no HUD.
9. **You keep off the gate because they might know you** (`you: they'd know me.`). The soldiers in the camp don't recognise you on sight: it's dark and you're no one.
10. **No soldier at the gate can be talked to.** There's no dialogue system with choices: the game has never had one, and this isn't the chapter to start.
