extends "res://tests/walk.gd"
## Phase 2.6: the whole prologue with its script, at 4x speed, from the
## chapter card to the "hold my hand" title card, and on into chapter two's
## card (3.5). Real inputs where you play (the walk over to Jamie, hide-and-seek
## twice: once breathing, once holding your breath, taking his hand, the
## doors); the level's traversal is tests/walk.tscn's job, so between beats
## it skips ahead (Mr Pryce's stretch, the cordon and the first gardens).
## Screenshots of every beat (50-69) when it runs with a window.
##     godot --path . res://tests/prologue.tscn
##     godot --headless --path . res://tests/prologue.tscn

const SPEED := 4.0

## Every caption shown: [speaker id, speaker name, text].
var said: Array = []
var main: Node
var p: Player
var j: Human
var b: Companion


func _init() -> void:
	suite = "prologue"


func _run() -> void:
	await _frames(2)
	SaveManager.delete_all()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
	SequencePlayer.disabled = false
	# 4x, with the physics stepped 4x as often: the same 1/60 s steps, so
	# nothing tunnels through a fence.
	Engine.time_scale = SPEED
	Engine.physics_ticks_per_second = int(60 * SPEED)
	Engine.max_physics_steps_per_frame = 32
	CaptionManager.line_shown.connect(func(sid: String, sname: String, _c: Color, text: String, _d: float):
		said.append([sid, sname, text]))
	SaveManager.new_game()
	await _wait(2.0)
	await _shot("50_chapter_card")
	await _until(func(): return _seq() != null and _seq().playing == "ch01/opening", 12.0)
	main = get_tree().current_scene
	p = _player()
	j = main.companion if main != null else null
	b = main.brain() if main != null else null
	area = main.area if main != null else null
	if p == null or j == null:
		_check(false, "chapter one starts with you and jamie")
		return _end()
	_check(_seq().playing == "ch01/opening" and not p.control,
			"chapter one opens with its scene, control off (%s)" % _seq().playing)
	_check(SaveManager.has_save("auto") and not ChapterManager.has_flag("done_ch01/opening"),
			"autosaved at chapter start, before the opening's done")

	await _opening()
	await _street()
	await _the_scratch()
	await _the_checkpoint()
	_end()


# ------------------------------------------------------------- (a) and (b)

func _opening() -> void:
	# You ring mum. Her answerphone.
	await _until_said("leave a message", 30.0)
	_check(_spoke("mum", "i'm probably on shift"), "mum's answerphone picks up")
	await _shot("51_ringing_mum")
	_check(j.pose == "draw", "jamie's on the floor drawing (%s)" % j.pose)
	await _until_said("come and look", 30.0)
	await _until(func(): return p.control, 8.0)
	_check(p.control, "you get control to go and look")
	await _walk_to(j.global_position.x - 30.0)
	await _until(func(): return _closeup_open(), 8.0)
	_check(_closeup_open() and _closeup_name() == "drawing", "his drawing, as a close-up (%s)" % _closeup_name())
	await _until_said("there. you're holding my hand", 20.0)
	await _shot("52_the_drawing")
	await _until_said("or else", 30.0)
	_check(j.pose == "shout", "the megaphone impression: hands round his mouth (%s)" % j.pose)
	await _wait(0.4)
	await _shot("53_or_else")
	_check(_spoke("jamie", "this is the line. stay in your homes. or else."), "the impression fills in {military}")
	await _until_said("he means it though", 20.0)

	# Hide-and-seek, go 1: hide under the stairs and breathe. He finds you.
	await _until_said("one. two. three.", 30.0)
	_check(p.control and j.pose == "count", "he counts at the wall, you've got control (%s)" % j.pose)
	var stairs := _spot("under_stairs")
	var cupboard := _spot("cupboard")
	_check(stairs != null and cupboard != null, "under the stairs and the cupboard upstairs")
	if stairs == null or cupboard == null:
		return
	await _walk_to(stairs.global_position.x)
	await _shot("54_counting")
	await _until(func(): return _is_target(p, "HidingSpot"), 2.0)
	p.reach.use()
	await _wait(0.2)
	_check(p.is_hidden() and p.hide.spot == stairs, "hidden under the stairs")
	await _until(func(): return j.global_position.y < -2060.0, 30.0)
	_check(j.global_position.y < -2060.0, "he goes up the stairs to look in the cupboard first (y=%.0f)" % j.global_position.y)
	await _until(func(): return absf(j.global_position.x - cupboard.global_position.x) < 20.0, 10.0)
	await _shot("55_seeking_upstairs")
	await _until_said("not in the cupboard", 10.0)
	await _until_said("found you!", 20.0)
	_check(not p.is_hidden() and ChapterManager.has_flag("seek_heard_you"), "you breathed: he heard you and found you")
	await _until_said("hold your breath this time", 10.0)
	_check(_spoke("jamie", "you breathe like a dog"), "and told you to hold your breath")

	# Go 2: under the stairs again, and hold your breath when he's there.
	await _until_said("one. two. three.", 30.0)
	await _until(func(): return _is_target(p, "HidingSpot"), 2.0)
	p.reach.use()
	await _wait(0.2)
	_check(p.is_hidden(), "hidden again")
	# He walks right past you to the stairs, checks the cupboard, then comes
	# back down to you: hold it then (you've only got 4 s).
	var looked := said.size()
	await _until(func(): return said.slice(looked).any(func(l): return (l[2] as String).contains("not in the cupboard")), 40.0)
	await _until(func(): return absf(j.global_position.y - stairs.global_position.y) < 6.0 \
			and absf(j.global_position.x - stairs.global_position.x) < 34.0 and j.global_position.y > -2010.0, 40.0)
	_press("sprint", true)
	await _wait(1.0)
	_check(p.hide.holding, "holding your breath ([sprint]) with him right there")
	await _shot("56_holding_your_breath")
	await _until_said("i give up", 8.0)
	_press("sprint", false)
	_check(_spoke("jamie", "i give up"), "you held it: he gives up")
	_tap("interact")                 # out you come
	await _until_said("you didn't even breathe", 12.0)
	_check(ChapterManager.has_flag("seek_won"), "you won hide-and-seek")

	# (b) The real megaphone. Hold my hand.
	await _until_said("this area is being evacuated", 20.0)
	_check(_named("megaphone") == "???", "the megaphone voice is ??? (%s)" % _named("megaphone"))
	_check(_spoke("megaphone", "make your way to the end of hazel road"), "evacuate: the end of hazel road")
	await _until_said("can you hold my hand?", 30.0)
	await _until(func(): return b.mode == Companion.Mode.FOLLOW, 4.0)
	await _walk_to(j.global_position.x + (14.0 if p.global_position.x > j.global_position.x else -14.0))
	await _until(func(): return _is_target(p, "CompanionHand"), 3.0)
	p.reach.use()
	await _until(func(): return b.is_holding(), 2.0)
	_check(b.is_holding(), "you take his hand")
	await _until_said("your hand's all sweaty", 10.0)
	await _shot("57_hold_my_hand")
	await _until(func(): return ChapterManager.has_flag("done_ch01/opening"), 20.0)
	_check(ChapterManager.has_flag("done_ch01/opening") and ChapterManager.has_flag("evacuate"),
			"the opening's done and the doors open")


# -------------------------------------------------------------------- (c)

func _street() -> void:
	await _walk_to(387.0)
	await _until(func(): return _is_target(p, "LaneDoor"), 2.0)
	p.reach.use()
	await _until(func(): return p.lane == Lanes.STREET, 3.0)
	_check(p.lane == Lanes.STREET, "out of the front door, hand in hand")
	await _until(func(): return SaveManager.last_checkpoint() == "c", 3.0)
	_check(SaveManager.last_checkpoint() == "c", "checkpoint c")
	await _walk_to(512.0, true)
	await _until_said("throw something. like in films.", 20.0)
	_check(_spoke("jamie", "throw something. like in films."), "the bottle hint, when you see mr pryce")
	_check(_spoke("jamie", "that's mr pryce"), "{neighbour} fills in")
	await _shot("58_throw_something")
	# Skip ahead to the last garden (walk.tscn plays Pryce, the cordon and
	# the gardens). Mr Pryce stays under his lamp in the first chunk, which
	# unloads behind you with him in it, alive.
	var pryce := _zombie()
	if pryce != null:
		if area.streamer.loaded.has(0) and not area.streamer.loaded[0].is_ancestor_of(pryce):
			pryce.reparent(area.streamer.loaded[0])
		_reset_zombie(pryce, Vector2(700, 0))
	await _skip_to(Vector2(1770, -1000))
	await _wait(0.5)
	var loaded := get_tree().get_nodes_in_group("zombies").filter(func(n): return n.persist_id == "pryce")
	var k := Area.id_key("pryce")
	var unloaded: bool = area.streamer.saved.has(k) and not area.streamer.saved[k].get("dead", false)
	_check(loaded.is_empty() and unloaded, "mr pryce is back on the street, unloaded and alive")


# -------------------------------------------------------------------- (d)

func _the_scratch() -> void:
	await _walk_to(1840.0)
	_check(SaveManager.last_checkpoint() == "d", "checkpoint d, before the gate (%s)" % SaveManager.last_checkpoint())
	_press("move_right", true)
	await _until(func(): return _seq().playing == "ch01/scratch", 8.0)
	_press("move_right", false)
	_check(_seq().playing == "ch01/scratch" and not p.control, "at the gate: the scratch, control gone")
	await _until(func(): return b.scratched, 6.0)
	_check(b.scratched, "jamie's scratched")
	await _shot("59_the_scratch")
	var z := _seq().actors.get("scratcher") as Zombie
	_check(z != null and z.persist_id == "pryce", "it's mr pryce, through the gate (%s)" % (z.persist_id if z else "none"))
	await _until_said("i'm fine. it's nothing.", 20.0)
	_check(z != null and z.dead, "you put him down")
	var pryces := get_tree().get_nodes_in_group("zombies").filter(func(n): return n.persist_id == "pryce")
	_check(pryces.size() == 1, "only one of him (%d)" % pryces.size())
	_check(j.pose == "hide_arm", "he hides the arm (%s)" % j.pose)
	await _shot("60_its_nothing")
	await _until(func(): return ChapterManager.has_flag("done_ch01/scratch"), 20.0)
	_check(p.control and b.is_holding(), "then his hand again, and you're off")
	var gate := area.find_child("GinnelBackB", true, false) as LaneDoor
	await _walk_to(gate.global_position.x)
	await _until(func(): return _is_target(p, "LaneDoor"), 2.0)
	p.reach.use()
	await _until(func(): return p.lane == Lanes.STREET, 3.0)
	await _walk_to(2130.0)
	await _until(func(): return SaveManager.last_checkpoint() == "e", 3.0)
	_check(SaveManager.last_checkpoint() == "e", "checkpoint e, back on the street")
	var saved := SaveManager.read("checkpoint")
	_check(bool(saved.get("world", {}).get("companion", {}).get("scratched", false)), "the save knows he's scratched")


# ------------------------------------------------------------- (e) and (f)

func _the_checkpoint() -> void:
	await _walk_to(2320.0)
	await _until_said("and then mum", 20.0)
	_check(_spoke("jamie", "and then mum"), "'and then mum.'")
	await _walk_to(2860.0)
	_press("move_right", true)
	await _until(func(): return _seq().playing == "ch01/checkpoint", 8.0)
	_press("move_right", false)
	_check(_seq().playing == "ch01/checkpoint" and not p.control, "the floodlit checkpoint, control gone")
	await _until_said("it's only a scratch", 90.0)
	_check(_spoke("jamie", "it's only a scratch."), "he says it: 'it's only a scratch.'")
	await _shot("61_only_a_scratch")
	await _until_said("let me see", 40.0)
	_check(_named("megaphone") == "marsh" and _named("commander") == "marsh",
			"marsh speaks in person: the megaphone voice is renamed (%s)" % _named("megaphone"))
	await _wait(0.6)
	await _shot("62_marsh")
	await _until(func(): return _closeup_open(), 30.0)
	_check(_closeup_name() == "marsh", "the close-up: he sees your face")
	await _wait(2.2)
	await _shot("63_closeup")
	await _until_said("hold that one", 20.0)
	await _until_said("i promise", 20.0)
	var last: String = CaptionManager._dialogue("ch01_jamie").sequences.last_line[0].text
	_check(last == "i'm fine, i promise, don't." and _spoke("jamie", last),
			"the last line, said by key (ch01_jamie:last_line): %s" % last)
	await _shot("64_last_line")
	await _until(func(): return ChapterManager.has_flag("jamie_shot"), 20.0)
	_check(main.ui.is_black(), "a hard cut to black")
	await _shot("65_black")
	await _until(func(): return not main.ui.is_black(), 10.0)
	await _wait(0.4)
	_check(p.pose == "reach_out", "back from black: they're holding you back (%s)" % p.pose)
	await _shot("66_held_back")
	await _until(func(): return ChapterManager.has_flag("truck_leaving"), 30.0)
	await _wait(1.6)
	await _shot("67_he_drives_off")
	await _until(func(): return ChapterManager.has_flag("alone"), 40.0)
	await _wait(2.2)
	await _shot("68_alone")
	await _until(func(): return main.ui.title_card.showing, 20.0)
	await _wait(1.5)
	var title: String = main.ui.title_card._title.text
	_check(title == "hold my hand", "the title card: hold my hand (%s)" % title)
	await _shot("69_hold_my_hand")
	# Straight on into chapter two's card, like a cold open.
	await _until(func(): return ChapterManager.current_id == "ch02", 30.0)
	await _until(func(): return main.ui.title_card._title.text == "alone", 10.0)
	await _wait(1.0)
	_check(ChapterManager.current_id == "ch02" and main.ui.title_card.showing
			and main.ui.title_card._heading.text == "chapter two" and main.ui.title_card._title.text == "alone",
			"then straight into chapter two's card: alone")
	await _shot("69b_chapter_two")
	await _until(func(): return main.area != null and main.area.area_name == "out of town", 20.0)
	_check(main.area != null and main.area.area_name == "out of town" and main.companion == null,
			"chapter two's level loads, and you're alone (%s)" % (main.area.area_name if main.area else "none"))


# ------------------------------------------------------------------ helpers

func _end() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	_finish()


func _seq() -> SequencePlayer:
	return get_tree().get_first_node_in_group("sequences") as SequencePlayer


func _spoke(sid: String, text: String) -> bool:
	for l in said:
		if l[0] == sid and (l[2] as String).contains(text):
			return true
	return false


func _named(sid: String) -> String:
	return CaptionManager.speaker_name(sid)


func _until_said(text: String, timeout: float) -> void:
	if not headless:
		timeout *= 3.0               # software rendering: slow frames, slow captions
	await _until(func():
		for l in said:
			if (l[2] as String).contains(text):
				return true
		return false, timeout)
	if not said.any(func(l): return (l[2] as String).contains(text)):
		_check(false, "nobody said '%s'" % text)


func _closeup_open() -> bool:
	var c := main.get_node_or_null("Closeup") as Closeup
	return c != null and c.showing != ""


func _closeup_name() -> String:
	var c := main.get_node_or_null("Closeup") as Closeup
	return c.showing if c != null else ""


func _spot(kind: String) -> HidingSpot:
	for n in get_tree().get_nodes_in_group("hiding_spots"):
		if n is HidingSpot and n.kind == kind and n.global_position.y < -1990.0:
			return n
	return null


## Jump ahead: you and Jamie (hand in hand) at `pos`, the chunks loaded first.
func _skip_to(pos: Vector2) -> void:
	area.streamer.prime(pos.x)
	p.teleport(pos)
	j.place(pos - Vector2(15, 0))
	await _frames(3)
