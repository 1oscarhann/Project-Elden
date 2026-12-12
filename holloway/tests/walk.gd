extends "res://tests/smoke.gd"
## Phase 2.5: walk the real Hazel Road (chapter one's level) end to end,
## without the script (SequencePlayer.disabled: no scenes play; captions
## still do), the way a player would: real inputs, Jamie following your
## route, the hidden retry checkpoints, and a death that brings you back to
## the last one. (tests/prologue.tscn plays it with the script.)
##     godot --path . res://tests/walk.tscn            (with screenshots)
##     godot --headless --path . res://tests/walk.tscn
##
## No. 14 -> out of the front door (checkpoint c) -> Mr Pryce and the bottle
## -> the cordon -> ginnel A -> the gardens: fence, shed, wall, fence
## (checkpoint d) -> the gate, ginnel B -> back on the street (checkpoint e)
## -> the floodlit evacuation point -> die -> back at checkpoint e.

var area: Area


func _init() -> void:
	suite = "walk"


func _run() -> void:
	await _frames(2)
	SaveManager.delete_all()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
	SequencePlayer.disabled = true
	SaveManager.new_game()
	await _wait(2.0)
	await _shot("30_chapter_card")
	await _wait(4.6)
	var main := get_tree().current_scene
	var p := _player()
	if p == null or main == null:
		_check(false, "chapter one loads")
		return _finish()
	area = main.area
	var j: Human = main.companion
	_check(ChapterManager.current_id == "ch01" and area.area_name == "hazel road",
			"a new game is chapter one on hazel road (%s, %s)" % [ChapterManager.current_id, area.area_name])
	_check(p.lane == Lanes.INTERIOR and p.control, "you start inside no. 14, in control")
	_check(j != null and j.lane == Lanes.INTERIOR, "jamie's there with you")
	# Every chunk's triggers (most chunks aren't loaded yet).
	var triggers := 0
	var scenes := []
	for i in area.chunk_count:
		var chunk := (load(area.chunk_path(i)) as PackedScene).instantiate()
		for n in chunk.find_children("*", "Area2D", true, false):
			if n is StoryTrigger:
				triggers += 1
				if n.plays != "":
					scenes.append(n.plays)
		chunk.free()
	_check(triggers == 6 and "ch01/scratch" in scenes and "ch01/checkpoint" in scenes,
			"the script's triggers are along the route (%d, scenes %s)" % [triggers, scenes])
	# Hide-and-seek needs a spot on each floor.
	var floors := {}
	for n in area.find_children("*", "Area2D", true, false):
		if n is HidingSpot and n.global_position.y <= -1990.0:
			floors[int(roundf(n.global_position.y))] = true
	_check(floors.has(-2000) and floors.has(-2080), "hiding spots on both floors of no. 14 (%s)" % [floors.keys()])
	await _shot("31_home")

	# -- (c) out of the front door: shut until the evacuation's announced
	await _walk_to(387.0)
	_check(_is_target(p, "LaneDoor"), "the front door gets the button, not jamie's hand")
	p.reach.use()
	await _wait(0.8)
	_check(p.lane == Lanes.INTERIOR, "the front door won't open before the evacuation (mum said)")
	ChapterManager.set_flag("evacuate")
	p.reach.use()
	await _until(func(): return p.lane == Lanes.STREET, 2.0)
	_check(p.lane == Lanes.STREET, "out of the front door onto the street")
	await _until(func(): return j.lane == Lanes.STREET, 4.0)
	_check(j.lane == Lanes.STREET, "jamie comes out after you")
	await _until(func(): return SaveManager.last_checkpoint() == "c", 2.0)
	_check(SaveManager.last_checkpoint() == "c" and SaveManager.has_save("checkpoint"),
			"checkpoint c: saved quietly on the doorstep (%s)" % SaveManager.last_checkpoint())
	await _wait(0.6)
	await _shot("32_out_the_door")

	# -- Mr Pryce under the lamp, between you and the ginnel. A bottle.
	var pryce := _zombie()
	_check(pryce != null and pryce.global_position.x > 600.0 and pryce.global_position.x < 980.0,
			"mr pryce is on the street between home and the ginnel (x=%.0f)" % (pryce.global_position.x if pryce else -1.0))
	if pryce == null:
		return _finish()
	_reset_zombie(pryce, Vector2(720, 0))
	pryce.set_facing(1)
	await _walk_to(420.0)
	p.reach.use()
	_check(p.thrower.held == "bottle", "picks up the bottle outside no. 14")
	await _walk_to(588.0)
	await _shot("33_pryce")
	p.set_facing(-1)
	_press("aim", true)
	await _wait(0.3)
	_press("aim", false)
	await _wait(0.1)
	var car := area.find_child("BehindCar560", true, false) as HidingSpot
	car.interact(p)
	await _until(func(): return pryce.brain.state == ZombieBrain.S.SEARCH, 3.0)
	_check(p.is_hidden() and pryce.brain.state == ZombieBrain.S.SEARCH,
			"the bottle smashes behind you and he goes to look (%s)" % pryce.brain.state_name())
	await _until(func(): return pryce.global_position.x < 520.0, 8.0)
	_check(pryce.global_position.x < 520.0 and not pryce.is_hunting(),
			"he shuffles past the car you're behind (x=%.0f)" % pryce.global_position.x)
	await _shot("34_hidden_pryce_passes")
	_tap("interact")
	await _wait(0.3)
	await _walk_to(680.0, true)
	await _walk_to(1004.0)
	_check(not pryce.is_hunting(), "and you get past him (%s)" % pryce.brain.state_name())

	# -- the cordon: the road's shut
	await _walk_to(1400.0)
	_check(p.global_position.x < 1292.0, "the line's cordon stops you at no. 22 (x=%.0f)" % p.global_position.x)
	CaptionManager.clear()
	_tap("jump")
	await _wait(0.4)
	var cap: CaptionDisplay = main.get_node("UI/Captions")
	_check(cap.current_text().contains("rattle"), "and you won't climb it ('%s')" % cap.current_text())
	await _shot("35_cordon")
	await _wait(3.0)

	# -- ginnel A, through to the gardens
	await _walk_to(1004.0)
	_check(_is_target(p, "LaneDoor"), "the ginnel gets the button")
	p.reach.use()
	await _until(func(): return p.lane == Lanes.GARDEN, 2.0)
	_check(p.lane == Lanes.GARDEN, "through ginnel a to the back gardens")
	await _until(func(): return j.lane == Lanes.GARDEN, 5.0)
	_check(j.lane == Lanes.GARDEN, "jamie follows you down the ginnel")
	await _wait(0.5)
	await _shot("36_gardens")

	# The fence, the shed roof, the wall top, down the other side.
	await _walk_to(1244.0)
	_tap("jump")
	await _wait(0.9)
	_check(p.global_position.x > 1262.0, "over the first fence (x=%.0f)" % p.global_position.x)
	await _walk_to(1386.0)
	_tap("jump")
	await _wait(0.9)
	_check(absf(p.global_position.y - -1058.0) < 3.0, "up onto the shed roof (y=%.0f)" % p.global_position.y)
	await _walk_to(1466.0)
	_tap("jump")
	await _wait(0.9)
	_check(absf(p.global_position.y - -1084.0) < 3.0, "onto the wall top (y=%.0f)" % p.global_position.y)
	await _until(func(): return absf(j.global_position.y - -1058.0) < 4.0 or absf(j.global_position.y - -1084.0) < 4.0, 5.0)
	await _shot("37_wall_top")
	await _walk_to(1600.0)
	_check(p.global_position.x > 1540.0 and absf(p.global_position.y - -1000.0) < 3.0,
			"down the far side (%.0f, %.0f)" % [p.global_position.x, p.global_position.y])
	await _until(func(): return j.global_position.x > 1510.0 and absf(j.global_position.y - -1000.0) < 4.0, 8.0)
	_check(j.global_position.x > 1510.0 and absf(j.global_position.y - -1000.0) < 4.0,
			"jamie takes the same way over the wall (%.0f, %.0f)" % [j.global_position.x, j.global_position.y])
	await _walk_to(1692.0)
	_tap("jump")
	await _wait(0.9)
	_check(p.global_position.x > 1710.0, "over the last fence (x=%.0f)" % p.global_position.x)
	await _walk_to(1810.0)
	await _until(func(): return SaveManager.last_checkpoint() == "d", 2.0)
	_check(SaveManager.last_checkpoint() == "d", "checkpoint d: the last garden, before the gate")
	await _until(func(): return j.global_position.x > 1712.0 and absf(j.global_position.y - -1000.0) < 4.0, 6.0)
	_check(j.global_position.x > 1712.0, "jamie's still with you (x=%.0f)" % j.global_position.x)

	# -- the gate, ginnel B, back to the street
	await _walk_to(1964.0)
	await _shot("38_the_gate")
	_check(_is_target(p, "LaneDoor"), "the gate gets the button")
	p.reach.use()
	await _until(func(): return p.lane == Lanes.STREET, 2.0)
	_check(p.lane == Lanes.STREET and absf(p.global_position.x - 1964.0) < 30.0,
			"through the gate and ginnel b, back on the street past the cordon (x=%.0f)" % p.global_position.x)
	await _until(func(): return j.lane == Lanes.STREET, 5.0)
	_check(j.lane == Lanes.STREET, "jamie comes through after you")
	await _walk_to(2120.0)
	await _until(func(): return SaveManager.last_checkpoint() == "e", 2.0)
	_check(SaveManager.last_checkpoint() == "e", "checkpoint e: on the street, before the evacuation point")
	var at_e := p.global_position

	# -- the evacuation point
	await _walk_to(2560.0)
	await _wait(0.4)
	await _shot("39_down_the_road")
	var lit := []
	for x in range(2500, 3301, 100):
		lit.append("%d:%.2f" % [x, LightSense.at(get_tree(), Vector2(x, 0))])
	_check(LightSense.at(get_tree(), Vector2(2940, 0)) > 0.6, "the floods light the gap where the soldiers stop you (%s)" % " ".join(lit))
	var seq: SequencePlayer = main.sequences
	var found := []
	for who in ["soldier_a", "soldier_b", "marsh", "truck", "patrol"]:
		if seq.actor(who) != null:
			found.append(who)
	_check(found.size() == 5, "the line's people and vehicles are there for the script to use (%s)" % [found])
	var feet := []
	for who in ["soldier_a", "soldier_b", "marsh"]:
		var a := seq.actor(who)
		if a != null and absf(a.global_position.y) < 2.0 and a.visible:
			feet.append(who)
	_check(feet.size() == 3, "the soldiers and marsh are standing on the road, there from the start (%s)" % [feet])
	var truck := seq.actor("truck") as Vehicle
	_check(truck != null and truck.flood_on and truck.facing == 1, "the truck faces down the road, its flood on")
	await _walk_to(3500.0)
	_check(p.global_position.x < 3334.0 and p.global_position.x > 2950.0,
			"the road ends at the line's barrier (x=%.0f)" % p.global_position.x)
	await _wait(0.6)
	await _shot("40_evacuation_point")

	# -- die: back to the last checkpoint, jamie and all
	var old_main := main.get_instance_id()
	p.health.damage(999.0, "fall")
	await _until(func(): return get_tree().current_scene != null \
			and get_tree().current_scene.get_instance_id() != old_main and _player() != null, 12.0)
	await _wait(1.2)
	p = _player()
	main = get_tree().current_scene
	_check(p != null and p.global_position.distance_to(at_e) < 40.0,
			"dying brings you back to checkpoint e (%s)" % (str(p.global_position) if p else "no player"))
	j = main.companion if main else null
	_check(j != null and j.global_position.distance_to(p.global_position) < 80.0, "with jamie beside you")
	await _shot("41_back_at_checkpoint")

	# -- a checkpoint reached during a scene waits for it to end
	SaveManager.blocked += 1
	SaveManager.checkpoint("test")
	await _frames(3)
	_check(SaveManager.last_checkpoint() == "e", "nothing saves while a sequence plays")
	SaveManager.blocked -= 1
	await _frames(3)
	_check(SaveManager.last_checkpoint() == "test", "the checkpoint saves the moment it ends")
	SaveManager.checkpoint("e")
	await _frames(2)
	_check(SaveManager.last_checkpoint() == "test", "each checkpoint only once")
	_finish()


## Walk (or sneak) to x with real input. Stops when there, or stuck.
func _walk_to(x: float, sneak := false, timeout := 40.0) -> void:
	var p := _player()
	var dir := signf(x - p.global_position.x)
	if dir == 0.0:
		return
	var act := "move_right" if dir > 0.0 else "move_left"
	if sneak:
		Input.action_press("crouch")
	Input.action_press(act)
	var t := 0.0
	var still := 0.0
	var last := p.global_position.x
	while t < timeout:
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		t += dt
		var px := p.global_position.x
		if (x - px) * dir <= 1.5:
			break
		still = still + dt if absf(px - last) < 0.05 else 0.0
		last = px
		if still > 1.0:
			break
	Input.action_release(act)
	if sneak:
		Input.action_release("crouch")
	await _frames(2)


## Is the thing the button would use right now of this class?
func _is_target(p: Player, cls: String) -> bool:
	var it := p.reach.best_interactable()
	return it != null and (it.get_script() as Script).get_global_name() == cls
