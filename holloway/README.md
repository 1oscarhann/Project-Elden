# hold my hand

*it's only a scratch.*

A 2D side-on zombie story game, 1 to 2 hours long, in **Godot 4.4 (GDScript)**.
Built from a copy of Night Shift: same look, same pipeline. See `docs/AUDIT.md`.

The working folder is still `holloway/` (the old working title). Every proper
name in the game lives in `data/names.json`.

**Run it:** open `holloway/project.godot` in Godot 4.4+ and press F5. Then pick
"new game" on the title screen.

## Phase 4.1: the soldiers, on their own

Chapter three's first step: the line's soldiers with a brain. There's no level
for them yet (that's 4.3), so try them in the sandbox: **F2** on the title
screen, walk right past the second car to where a streetlight is out, and
press **F8** to put a patrolling soldier ahead of you. **F3** shows what he's
thinking.

- **He patrols** his route with a torch: a light clamped under his rifle. It lights whatever he points it at, you included, and the dead see you better in it too.
- **A glimpse** (or a noise) makes him suspicious: `who's there?`, the torch on it, then he walks over and looks both ways. Hide somewhere he didn't see you go and he gives up (`nothing.`) and goes back to his round.
- **Seen properly** is a shout, the alarm, and a 0.9 s aim. Get out of his line of sight in that beat or you're shot: a hard cut to black, one gunshot, `they didn't ask.`, then your last save.
- **He watched you hide?** He walks over, pulls you out, and that's it.
- **Throw a bottle** past him and he goes to look.
- **He shoots the dead** he sees. Every shot is a gunshot, so more of them come running.
- **The alarm** is a siren (the dead come to it too), every floodlight on, and every soldier running to where you were. It winds down after a while with nothing new.
- **A searchlight** sweeps the ground. When it touches you it slows down (the sentry isn't sure), and that's your cue to move. Stay in it for 0.6 s and it's the alarm.

![patrol](docs/screens/line_01_patrol_torch.png)
![suspicious](docs/screens/line_02_suspicious.png)
![aim](docs/screens/line_03_aim.png)
![engage](docs/screens/line_06_engage_shot.png)
![searchlight](docs/screens/line_07_searchlight.png)

## Art and camera pass (after your ch1-ch2 review)

Before on the left, after on the right (`docs/screens/artpass/`, made from
the same test runs before and after).

1. **The checkpoint scene, in close.** From `marsh: let me see.` the camera cuts in to 4x on Jamie, Marsh and the soldiers. For his last line it's 5x on his face (with you held at the edge of the frame). At the cut to black it's back to 1x.
   - New: the sequence `camera` step takes `"zoom"` (whole numbers only; it cuts, never eases).
   ![checkpoint](docs/screens/artpass/01_checkpoint_zoom.jpg)
2. **Jamie.** The hoodie is a washed-out mustard now, not a yellow blob. He has a kid's face: a round head, big dark eyes, a cheek and a button nose, and a fringe under the hood.
   ![jamie](docs/screens/artpass/02_jamie.jpg)
3. **Dawn vs night.** Dawn is lighter and colder now, with lower contrast:
   - the darkness goes to (0.64, 0.68, 0.77);
   - the moon goes weak, grey and high, so it barely models anything;
   - the post FX hazes it (the darks lift towards a cold grey) and it's greyer still;
   - the dawn sky is lighter all over, with a wide pale band at the horizon, and the far hills are hazed into it.
   ![dawn](docs/screens/artpass/03_dawn_bypass.jpg)
   ![dawn route](docs/screens/artpass/04_dawn_route.jpg)
4. **The line's camp in the valley.** It's drawn in perspective now, not as a flat grid:
   - the near fence is low and wide, the far one high and narrow;
   - floodlight masts throw cones down through the haze onto pools of wet mud;
   - tents, portacabins and trucks stand as silhouettes against the pools;
   - there's a double fence, and the razor wire is only visible where it's lit;
   - there's a watchtower at each corner, and the near two sweep searchlights out over the valley;
   - the gate has lamps and a guard hut, there's a glow over the whole camp, and one truck is idling with its lights on.
   ![camp](docs/screens/artpass/05_camp.jpg)
5. **The bypass bridge.** It's 224 wide now, not 320, and lower. The concrete is dark and stained: water from every joint, lime, rust from the bearings and the rail, soot and road spray at the bottom, lichen. There are tags and throw-ups wherever someone could reach. Under it is pitch black. The line's stencil is on the beam now (it used to float over the rail).
   ![bridge](docs/screens/artpass/06_bridge.jpg)
6. **Cross-sections at 2x.** In the petrol shop, the farmhouse and the barn, the camera cuts in to 2x on the inside, so it fills the screen. It cuts back out at the door.
   - New: `SECTIONS` `"zoom": 2` → `HouseSection.zoom`. A `CameraZone` can have its own `zoom` too.
   ![interiors](docs/screens/artpass/07_interiors.jpg)

### What to test

1. **Chapter one's checkpoint** (new game, or load before it). Does 4x, then 5x for his last line, feel right? Or is it too much, too soon?
2. **Jamie** under the floodlights: does he read as a kid now?
3. **Sleep in the petrol station.** Does dusk feel like a different time from dawn, and dawn like morning? Try **F7** anywhere out of town to flip between them.
4. **The top of the hill**: the camp.
5. **The bridge**: walk under it, press into a pier.
6. **Go inside** the petrol shop, the farmhouse and the barn: is 2x right, or do you lose too much of the room?

## Phase 3.5: chapter two, "alone", with its script

Chapter two plays from its card to the next one. Chapter one's ending runs
straight into it: the `hold my hand` card, then `chapter two / alone`, like a
cold open. Almost no words: you (to the answerphone), mum (her answerphone,
word for word the same every time) and {villain} (the broadcast).

| | |
|---|---|
| ![card](docs/screens/110_chapter_two_card.png) | **The card.** Straight on from chapter one's. |
| ![dawn](docs/screens/111_dawn.png) | **(a) Dawn.** It opens where chapter one stopped: you're still kneeling by him in the grey first light. Then you get up, and the rest is yours. |
| ![hand](docs/screens/112_his_hand.png) | **His hand, one last time.** `e` by him: you kneel at his side and hold it. A soft sound, no caption, no words. You let go when you choose (`e`, or any move). |
| ![drawing](docs/screens/113_the_drawing.png) | **His drawing**, on the road by his head. Picking it up gives chapter one's close-up again, in flat grey dawn light this time. It stays with you (`has_drawing`). |
| ![phone](docs/screens/114_the_phone.png) | **(b) Leaving him, the game asks once.** You stop, and the phone comes out in your hand: mum on the screen, a pale call button. `q` rings her. Walking off puts it away, and that's your answer. |
| ![ringing](docs/screens/115_ringing.png) | **It rings in your ear.** Her answerphone, your first message. |
| ![sleep](docs/screens/116_sleep.png) | **(c) The petrol station's office.** `e` on the floor by the safe spot: you sit down against the wall and the day goes by under black. |
| ![dusk](docs/screens/117_dusk.png) | **Dusk.** The windows' grey light is moonlight now, the back door opens, and there's a hidden checkpoint. |
| ![radio](docs/screens/118_the_radio.png) | **(d) The radio car**, still playing the line's broadcast on a loop: `marsh: this is the line. if you are infected, stay where you are. help is coming. survivors: make your way to the nearest checkpoint. you will be looked after.` Static from a way off; the words only up close. Walk away and they stop mid-line. |
| ![camp](docs/screens/119_the_camp.png) | **(f) The top of the hill.** The valley, the line's camp lit in it. |
| ![last](docs/screens/120_last_call.png) | **The last call**, if your phone still has charge. It dies partway through her message: `mum: hi, it's me. i'm prob`. |
| ![three](docs/screens/121_chapter_three.png) | **Chapter three / the line.** Then the title screen: chapter three isn't built yet. |

### What to test

1. **New game** and play chapter one to the end: the `hold my hand` card should run straight into `chapter two / alone`. Or **F4** on the title screen starts chapter two.
2. **Hold his hand.** Stay as long as you want. Let go with `e`, or by moving.
3. **Pick up his drawing.** Is flat dawn light right for the close-up, or too bright?
4. **Walk east past the barriers.** The phone comes out. Try both: ring her (`q`), and walk away instead.
5. **The petrol station.** The back door says `not yet. i need to sleep.` Sleep on the office floor.
6. **The radio car on the bypass.** Hide behind the cars near it and listen. Walk away mid-line.
7. **Use the phone a lot before the hill** until it's dead, then go up the hill: there's no last call. Or save some charge and hear it die.
8. **The card at the end**, then the title. "Continue" brings you back to the hill (the last checkpoint) until chapter three exists.

Tell me: does the phone offer read without a prompt? Does the broadcast's last line (`you will be looked after.`) land, or is it too much?

## Phase 3.4: out of town (chapter two's level)

The whole of chapter two's ground, about 9.5k px in 13 streamed chunks: from
where chapter one stopped, out of town, along the bypass and up to the hill.
(Its script is 3.5, above.)

| | |
|---|---|
| ![checkpoint](docs/screens/90_dawn_checkpoint.png) | **The checkpoint at dawn.** Where chapter one stopped: the floods dead, the barriers pushed aside, Jamie where he fell. The truck's tyre tracks lead off east. |
| ![alley](docs/screens/91_alley_dawn.png) | **Behind it**, the back lane: the waste ground, then the alley behind the last terraces, over four fences. |
| ![edge](docs/screens/92_edge_of_town.png) | **The edge of town.** The line's paint between the floors: STAY INDOORS, a search mark, CLEARED. |
| ![petrol](docs/screens/93_petrol_dawn.png) | **The petrol station.** The line's barrier shuts the slip road beyond it (`you: too high.`). |
| ![inside](docs/screens/94_petrol_inside_dawn.png) | **The shop, cut open**: the counter, the office, the safe spot. The store's back door won't open yet (`you: not yet. i need to sleep.`): you sleep here first (3.5). |
| ![field](docs/screens/95_field_night.png) | **Night. Out of the back door**, into the field along the foot of the embankment. The bypass is up there. |
| ![jam](docs/screens/96_bypass_jam.png) | **The jam.** Ten cars, two with their batteries going, the burning one, the radio car. A horde of seven walks it. |
| ![bridge](docs/screens/97_under_the_bridge.png) | **Under the bridge**: the black under the deck, two piers to press into while they pass. |
| ![van](docs/screens/98_the_van.png) | **The looted van**, the crossroads' mark on it, and one of theirs dead on the road. |
| ![lane](docs/screens/99_the_lane.png) | **The lane** between hedgerows, a field gate to the field behind. |
| ![farm](docs/screens/100_farm.png) | **The farm.** The tracks turn up here. One of the line, turned, in the yard under the lamp. |
| ![farmhouse](docs/screens/101_farmhouse.png) | **The farmhouse, cut open**: front door to the yard, back door to the field, a safe spot upstairs. |
| ![field](docs/screens/103_farm_from_the_field.png) | **The farm from the field**: the house's and the barn's back doors. Either way round works. |
| ![view](docs/screens/102_the_view.png) | **The hill.** The hedges end, the far hills sink, and the valley opens with the line's camp in it, lit. |

### What to test

1. **F4 on the title screen** starts chapter two (debug builds). You're at the checkpoint at dawn, phone on.
2. **Walk it west to east.** Try both lanes in town: the street, or the alley behind (in at the ginnel, over the fences).
3. **At the petrol station** the back door's shut until you've slept (the office floor, 3.5; or **press F7**): it goes dark over 2 s, the dying headlights on the bypass come on, and the back door opens.
4. **Get past the horde three ways:**
   - along the road: behind the cars, or in one (five have a door open)
   - the hard shoulder under the bridge, flat to a pier
   - down in the field, and up the far path past the jam
5. **The farm**: through the house front to back, or round through the field gates. The barn's big door opens onto the yard.
6. **Up the hill.** Does the valley opening land?
7. **Die anywhere** (walk into them). You come back at the last hidden checkpoint: after the checkpoint, outside the back door, before the farm, before the hill.
8. **F7 again** anywhere flips it back to dawn, for comparing.

Tell me: is it too long, too short or too empty between set pieces? Is the bypass too easy with three ways round?

## Phase 3.3: the countryside, lit

Chapter two's art (no level yet: that's 3.4). `tests/country.tscn` builds each
place as a diorama and shoots it at night (by the moon) and at dawn.

| | |
|---|---|
| ![bypass](docs/screens/70_bypass_night.png) | **The bypass jam at night.** Abandoned cars, two with their headlights still on and the batteries going. The burnt one's still burning. The looted van has the crossroads' mark on it, a dead raider is on the hard shoulder, and the line's camp glows on the horizon. |
| ![dead](docs/screens/82_bypass_batteries_dead.png) | **A few seconds later:** the headlights have dimmed, gone brown, stuttered and died. Only the fire's left. |
| ![petrol](docs/screens/72_petrol_night.png) | **The petrol station**: the canopy, the pumps, a car left at one with its lights dying, STAY INDOORS sprayed on the shutter. |
| ![lane](docs/screens/74_lane_night.png) | **A lane between hedgerows** by moonlight: the field gate, an oak and a dead ash in the hedge line, the field beyond. |
| ![farm](docs/screens/76_farm_night.png) | **The farm**: the house (with the line's search mark by the door), the barn, and the yard lamp somebody left on. |
| ![fields](docs/screens/78_fields_night.png) | **The fields under the bypass**: the back lane runs along the embankment, and the bridge is the way through. EVAC sprayed on the deck. |
| ![valley](docs/screens/80_valley_night.png) | **From the hill**: the valley, and the line's camp lit up in it (where chapter two ends). |
| ![dawn](docs/screens/71_bypass_dawn.png) | **Dawn**: grey-blue, a pale band low in the sky, every battery flat. (Every place has a dawn shot: 71 to 81, odd numbers.) |
| ![inside](docs/screens/86_farmhouse_inside_night.png) | **Cut open**: the farmhouse, with the oil lamp still burning downstairs. The petrol shop (84/85) and the barn with its hayloft (88/89) are the others. |

### What to test

1. **Watch it live:** open `tests/country.tscn` in the editor and press F6 (run current scene). It flies through every place at night, then again at dawn.
   - At night, watch the bypass: the fire flickers and flares, and the two cars' headlights dim, yellow, stutter and go out.
   - The yard lamp is cold and white, not orange like the town's streetlights.
2. **Look at the shots** (`docs/screens/70` to `89`). Are any of them too dark on your screen? It's meant to be moonlight: you should make out the hedges and the fields, not much more.
3. Tell me what doesn't feel like the English countryside at 3 a.m. Before 3.4 builds the level is the cheap time to change art.

## Phase 3.2: hordes, and the countryside's dead

| | |
|---|---|
| ![horde](docs/screens/29_horde.png) | **A horde of six**, moving as one: a road worker in hi-vis, a farmer, one of the line's own (red armband), and the rest. Out of step, the odd one stopping to sway. |
| ![turns](docs/screens/30_horde_turns.png) | **One hears something, they all turn**, and each goes to look on its own. Once they've all given up, they form up again and carry on. |

### What to test (sandbox: F2 on the title, then F6 for a horde ahead of you; F3 shows them)

1. **Watch them walk.** A loose pack, not marching: each at its own pace, the odd one stopping, the pack waiting for stragglers.
2. **Throw a bottle near the back of the pack.** The one that hears turns, and so do the rest. They go and look, each its own way. Hide and wait: they give up and form up where they ended up.
3. **Get seen by one** (stand in a streetlight). The rest come running.
4. **Hit one.** Same: the lot of them.
5. **Walk away a long way, then come back.** They're where you left them, and any you put down are still down.
6. **Save and load near them:** same pack, same dead.

## Phase 3.1: your phone (chapter two starts here)

Phase 3 is chapter two, "alone" (spec: `docs/phases/phase03_alone.md`). Step one
is the phone: from chapter two on, `q` (pad Y) rings mum. It always goes to her
answerphone, and the battery runs out.

| | |
|---|---|
| ![call](docs/screens/27_phone_call.png) | **A call, in the dark.** The screen lights your face, so a zombie that couldn't see you now can. The handset in the corner shows mum, the call, and a red battery. |
| ![dead](docs/screens/28_phone_dead.png) | **Dead.** The last of the battery goes on a call: her message cuts off mid-word. After that you can still lift it. Nothing happens. |

### What to test (in the sandbox: F2 on the title screen; the phone is on there)

1. **Press `q`.** You look at the screen, then put it to your ear. Three rings, then `mum: hi, it's me. i'm probably on shift. leave a message.`, the beep, and your first message.
2. **Call again.** Same answerphone, word for word, and your next message. Some calls you say nothing and just hang up.
3. **Hang up.** Move, crouch or stand up, press `q` again, or press `e`/swing/aim: the phone goes away mid-call, and so do her words.
4. **The light.** Stand in the dark between two streetlights near Mr Pryce (F3 shows his sight). Lift the phone: he sees you from about twice as far.
5. **Talking is noise.** F3 shows a small ring when you speak into it.
6. **The battery** starts at 19% (the corner shows it). About 4 calls in, her message cuts off, `i'm prob`, and the screen goes black. `q` after that: you look at the dead phone and put it away.
7. **Saves.** Save at a safe spot, call, load: the battery is back where it was.

## Phase 2.6: chapter one, "jamie": the whole prologue

```
the boot card → title → new game → "chapter one / jamie" → No. 14 → ... → "hold my hand" → title
```

Chapter one from its card to the `hold my hand` title card, about 10 to 15
minutes, no loading screens. All the words are in `data/dialogue/ch01_jamie.json`
and the scenes in `data/sequences/ch01/`.

| | |
|---|---|
| ![mum](docs/screens/51_ringing_mum.png) | **(a) No. 14.** You ring mum. Her answerphone. Jamie's on the floor, drawing. |
| ![drawing](docs/screens/52_the_drawing.png) | **His drawing**: the three of you, mum in her work coat, your massive hand holding his. |
| ![or else](docs/screens/53_or_else.png) | **The impression.** `this is the line. stay in your homes. or else.` |
| ![seek](docs/screens/56_holding_your_breath.png) | **Hide-and-seek**: you hide, he counts and comes looking. Hold [sprint] when he's right by you, or he hears you breathing. |
| ![hand](docs/screens/57_hold_my_hand.png) | **(b) The megaphone**: evacuate to the end of Hazel Road. `can you hold my hand?` |
| ![pryce](docs/screens/58_throw_something.png) | **(c) Down the road.** `throw something. like in films.` |
| ![scratch](docs/screens/59_the_scratch.png) | **(d) The gate.** Mr Pryce comes through it. Jamie gets in front of you. |
| ![nothing](docs/screens/60_its_nothing.png) | `i'm fine. it's nothing.` |
| ![scratch](docs/screens/61_only_a_scratch.png) | **(e) The checkpoint.** `it's only a scratch.` |
| ![closeup](docs/screens/63_closeup.png) | **Marsh.** He looks at you. |
| ![held](docs/screens/66_held_back.png) | After the shot (a hard cut to black). |
| ![alone](docs/screens/68_alone.png) | **(f)** Alone. The truck's lights going down the road. |
| ![title](docs/screens/69_hold_my_hand.png) | |

### What to test

1. **New game.** The phone rings out to mum's answerphone, then Jamie calls you over. Walk to him to see the drawing.
2. **The impression**, then **hide-and-seek**. He counts in the kitchen: hide under the stairs or in the cupboard upstairs.
   - Breathe while he's standing by you and he finds you.
   - Hold [sprint] (4 s of breath at most) and he gives up. Come out to finish.
   - Try not hiding at all, or coming out early: he calls it cheating and counts again. After three goes it ends either way.
3. **Try the front door before the megaphone**: Jamie says mum said not to.
4. **The megaphone.** When he asks to hold your hand, `e` takes it (wherever you're standing). Wait and he says please.
5. **The street**: the line about Pryce and the bottle, then the cordon, the ginnel and the gardens (all as in 2.5).
6. **The gate at ginnel B** (after the last fence): the scratch. You lose control for a moment. Then he hides his arm.
7. **Walk to the floodlights.** From there it plays out by itself, to the title card and back to the title screen.
8. **Checkpoints**: die on the street (Pryce) and you're back on the doorstep. Quit during the opening and continue, and the opening plays again from the start.

## Phase 2.5: Hazel Road, the prologue's level

The whole of chapter one's level, west to east (tests/walk.tscn walks it with the scenes switched off):

| | |
|---|---|
| ![home](docs/screens/31_home.png) | **No. 14.** You start downstairs with Jamie. Under the stairs and the cupboard in his room upstairs are the hide-and-seek spots. |
| ![pryce](docs/screens/33_pryce.png) | **The street.** Mr Pryce under the lamp between you and the ginnel. A bottle outside the door (and one in the kitchen). |
| ![cordon](docs/screens/35_cordon.png) | **The cordon.** The line's barrier across the road at No. 22, a crashed car against it. You won't climb it. |
| ![gardens](docs/screens/37_wall_top.png) | **The gardens**, through ginnel A (18/20): a fence, the shed roof, the wall, another fence. Jamie takes the same way. |
| ![gate](docs/screens/38_the_gate.png) | **The gate** at ginnel B (26/28), back to the street past the cordon, where the scratch happens. |
| ![evac](docs/screens/40_evacuation_point.png) | **The evacuation point.** Two floodlights, the patrol 4x4, two soldiers, Marsh, the truck with its flood on, and the barrier. |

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
godot --headless --path holloway res://tests/smoke.tscn     # the sandbox: every system
godot --headless --path holloway res://tests/walk.tscn      # hazel road, end to end, no scenes
godot --headless --path holloway res://tests/prologue.tscn  # chapter one with its script, at 4x
godot --headless --path holloway res://tests/country.tscn   # chapter two's art: the pieces, the lights
godot --headless --path holloway res://tests/out_of_town.tscn  # chapter two's level, end to end, no scenes
godot --headless --path holloway res://tests/alone.tscn     # chapter two with its script, at 4x
godot --headless --path holloway res://tests/title.tscn     # new game over a save
```

**alone** (45 checks) plays chapter two with its script, at 4x speed, with real inputs where you play (the dead are held still; the countryside is skipped, out_of_town walks it):
- the card, the opening (kneeling by him), getting up
- his hand: you kneel at his side, it holds for as long as you like, no caption, you let go
- his drawing: the close-up in dawn light, `has_drawing`, gone from the road
- the phone offered once: it waits, costs nothing until you ring; you ring, her answerphone, your first message
- the petrol station: dawn through the windows, the sleep, dusk, moonlight through the windows, the checkpoint, the back door
- the radio: silent from afar, the broadcast up close by {villain}, on a loop, stopping when you walk away
- the hill: the camp, the last call dying partway through her message, the card `chapter three / the line`, the title screen
Rendered, it writes `docs/screens/110` to `121`.

**out_of_town** (56 checks) walks chapter two's level from end to end with the scenes off (the zombies are held still so it can walk past them):
- the level's pieces: 12 door pairs, the hides (5 in cars, 6 behind cars, 2 piers, 3 bales), the checkpoints, ten jam cars
- dawn: the alley's fences and gates, the slip road's refusal, the shop, the back door locked
- dusk: it goes dark, the dying headlights come on, the back door opens into the field
- the bypass: up the bank, the horde of seven, in a car and out, flat to a pier and out, down the far path and back up
- the field gates, through the farmhouse front to back, into the barn from the field and out of its big door
- the hill: the valley shows, the far hills and the camp's glow are gone, the track ends
- die at the top: back at the hill checkpoint, still night
Rendered, it writes `docs/screens/90` to `103`.

**country** (19 checks) checks chapter two's art without a level:
- every texture is there at its size
- the three cross-sections build: their stairs, ladder, hides and safe spot all stand on floors
- a jam car's headlight sits on its lens, lights what's in front of it, and dies with the battery
- the burnt car's fire flickers, and standing by it you're lit
- the yard lamp is lit
Rendered, it shoots every place at night and at dawn (`docs/screens/70` to `89`).

**prologue** (48 checks) plays chapter one with its script, at 4x speed. It uses real inputs where you play:
- the phone and the drawing
- hide-and-seek twice: found once for breathing, then holding your breath until he gives up
- taking his hand, and the doors (shut until the megaphone)
- the bottle hint
- the scratch (the same Mr Pryce, brought to the gate)
- the checkpoint: the tagline, the rename, the close-up, the last line by key, the cut
- the title card, and straight on into chapter two's card and level

It skips Pryce's stretch and the first gardens, which walk plays.

**walk** (42 checks) plays chapter one's level with real inputs, scenes off. It covers:
- the front door, shut until the evacuation, then out of it
- the bottle and the car past Mr Pryce
- the cordon
- the ginnel
- the fence, shed, wall and fence, with Jamie on each
- the gate
- the evacuation point (the floods, the line's actors)
- the three checkpoints
- dying back to the last one

**smoke** runs 125 checks: the title screen and names, the title card, captions, streaming, noise → alert → search, sight → chase → grab → struggle, melee, hiding, throwing, doors across all three lanes, stairs, ladders, safe-spot save/load, renames, vault/mantle, the back door, Jamie (following, hand in hand, hiding together, catching up, saved), sequences, the line (soldiers, Marsh, the truck, a gunshot every zombie in range runs at), your phone (the answerphone, the light, hanging up, the battery dying, the save), and a horde (moving as a pack, all turning, regrouping, streaming out and back, saved).

Without `--headless` it also writes the screenshots in `docs/screens/`.

## Regenerating

```bash
python3 tools/gen_art.py        # every sprite, tile and normal map
python3 tools/build_area.py     # every area from tools/areas/ (or: build_area.py hazel_road)
```

Docs: `CLAUDE.md` (rules and architecture), `PROGRESS.md`, `CONTROLS.md`, `CREDITS.md`, `docs/AUDIT.md`.
