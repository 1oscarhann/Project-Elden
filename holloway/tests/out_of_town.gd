extends "res://tests/smoke.gd"
## Phase 3.4: walk chapter two's level (areas/out_of_town) end to end, with
## the scenes off (SequencePlayer.disabled) and the dead kept still (every
## zombie `scripted`: this is the level's ways through, not its stealth),
## at 3x with real inputs. The sleep scene is phase 3.5's: here the test
## sets `dusk` itself in the office.
##     godot --path . res://tests/out_of_town.tscn            (with screenshots)
##     godot --headless --path . res://tests/out_of_town.tscn
##
## Jamie at dawn -> west to ginnel B -> the gardens' end and the alley, over
## four fences (checkpoint a_back) -> ginnel C -> back along the street
## (checkpoint a) -> the petrol station: the slip road's shut, the back door
## won't open -> dusk -> out of the back into the field (checkpoint jam) ->
## up the embankment onto the bypass: the jam, inside a car, a pier under the
## bridge -> down and up the far path -> the lane, a field gate -> (checkpoint
## farm) the farmhouse, front to back, the field, the barn, back to front ->
## the hill (checkpoint hill) -> the view -> the end of the track -> die ->
## back at the hill, still night.

const SPEED := 3.0

var area: Area
var main: Node
var calm := true


func _init() -> void:
	suite = "out_of_town"


func _run() -> void:
	await _frames(2)
	SaveManager.delete_all()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
	SequencePlayer.disabled = true
	get_tree().physics_frame.connect(_calm_zombies)
	SaveManager.new_game("ch02")
	await _until(func(): return _player() != null and _player().control, 15.0)
	var p := _player()
	main = get_tree().current_scene
	if p == null or main == null or main.area == null:
		_check(false, "chapter two loads")
		return _finish()
	area = main.area
	Engine.time_scale = SPEED
	_check(ChapterManager.current_id == "ch02" and area.area_name == "out of town",
			"a chapter two game is out of town (%s, %s)" % [ChapterManager.current_id, area.area_name])
	_check(p.lane == Lanes.STREET and absf(p.global_position.x - 940.0) < 40.0 and ChapterManager.get_flag("phone"),
			"you start on the road by the checkpoint, your phone on you (%s)" % p.global_position)
	_check(main.companion == null, "no jamie walking with you")
	await _wait(0.5)

	# -- (a) dawn at the checkpoint
	_check(TimeOfDay.current == "dawn" and _dark_is("dawn") and area.get_node("Moonlight").phase == "dawn",
			"it's dawn: the darkness and the moon say so (%s)" % (area.get_node("Darkness") as CanvasModulate).color)
	var body := area.actor("jamie_body") as Human
	_check(body != null and body.pose == "dead" and absf(body.global_position.y) < 2.0
			and absf(body.global_position.x - 884.0) < 4.0,
			"jamie lying where he fell (%s)" % (str(body.global_position) if body else "missing"))
	var floods := ["FloodWest", "FloodEast"].filter(func(f): return area.actor(f) != null and not area.actor(f).on)
	_check(floods.size() == 2, "the floods are there, dead (%s)" % [floods])
	_check(_layer("SkyDawn") > 0.9 and _layer("SkyNight") < 0.05 and _layer("Skyline") > 0.9 and _layer("Valley") < 0.05,
			"the dawn sky over the town's roofs (dawn %.2f night %.2f roofs %.2f valley %.2f)"
			% [_layer("SkyDawn"), _layer("SkyNight"), _layer("Skyline"), _layer("Valley")])
	_level()
	await _shot("90_dawn_checkpoint")

	# -- the gardens' end and the alley: ginnel B, four fences, ginnel C
	await _walk_to(-64.0)
	_check(_is_target(p, "LaneDoor"), "ginnel b gets the button")
	await _door(p, Lanes.GARDEN)
	_check(p.lane == Lanes.GARDEN, "through ginnel b to the gardens' end")
	for fx in [192.0, 640.0, 1300.0, 1748.0]:
		await _walk_to(fx - 16.0)
		_tap("jump")
		await _wait(0.9)
		_check(p.global_position.x > fx + 4.0, "over the fence at %d (x=%.0f)" % [fx, p.global_position.x])
		if fx == 640.0:
			await _walk_to(1120.0)
			_check(SaveManager.last_checkpoint() == "a_back", "checkpoint a_back in the alley (%s)" % SaveManager.last_checkpoint())
			await _shot("91_alley_dawn")
	await _walk_to(2004.0)
	await _door(p, Lanes.STREET)
	_check(p.lane == Lanes.STREET and absf(p.global_position.x - 2004.0) < 30.0, "out of ginnel c onto the street")
	await _walk_to(1280.0)
	await _until(func(): return SaveManager.last_checkpoint() == "a", 2.0)
	_check(SaveManager.last_checkpoint() == "a", "checkpoint a, past the checkpoint (%s)" % SaveManager.last_checkpoint())
	await _walk_to(1620.0)
	await _shot("92_edge_of_town")

	# -- (c) the petrol station: the slip road's shut, the back door won't go
	await _walk_to(2600.0)
	await _shot("93_petrol_dawn")
	await _walk_to(3200.0)
	_check(p.global_position.x < 3004.0, "the line's barrier shuts the slip road (x=%.0f)" % p.global_position.x)
	CaptionManager.clear()
	_tap("jump")
	await _wait(0.4)
	var cap: CaptionDisplay = main.get_node("UI/Captions")
	_check(cap.current_text().contains("too high"), "and you won't climb it ('%s')" % cap.current_text())
	await _wait(1.5)
	CaptionManager.clear()
	await _walk_to(2743.0)
	await _door(p, Lanes.INTERIOR)
	_check(p.lane == Lanes.INTERIOR, "into the shop by the front door")
	var safe := area.find_child("Safe", true, false)
	_check(safe is SafeSpot and absf(safe.global_position.x - 2855.0) < 4.0, "the back office is a safe spot")
	await _shot("94_petrol_inside_dawn")
	await _walk_to(2897.0)
	p.reach.use()
	await _wait(0.8)
	_check(p.lane == Lanes.INTERIOR and cap.current_text().contains("not yet"),
			"the back door won't open yet ('%s')" % cap.current_text())
	await _wait(1.5)
	CaptionManager.clear()

	# -- dusk (the sleep scene is 3.5's: the test sets the flag)
	ChapterManager.set_flag("dusk")
	await _wait(3.0)
	_check(TimeOfDay.current == "night" and _dark_is("night") and area.get_node("Moonlight").phase == "night",
			"you slept through the day: it's night")
	await _door(p, Lanes.GARDEN)
	_check(p.lane == Lanes.GARDEN, "out of the back door into the field")
	await _walk_to(3000.0)
	await _until(func(): return SaveManager.last_checkpoint() == "jam", 2.0)
	_check(SaveManager.last_checkpoint() == "jam", "checkpoint jam, where the ways split (%s)" % SaveManager.last_checkpoint())
	_check(_layer("SkyNight") > 0.9 and _layer("SkyDawn") < 0.05, "a night sky now")
	await _shot("95_field_night")

	# -- (d) up the embankment onto the bypass
	await _walk_to(3365.0)
	await _door(p, Lanes.STREET)
	_check(p.lane == Lanes.STREET and absf(p.global_position.x - 3365.0) < 30.0, "up the worn path onto the carriageway")
	await _wait(0.5)
	var car2 := area.find_child("Car2", true, false) as JamCar
	var radio := area.find_child("RadioCar", true, false) as JamCar
	var burning := area.find_child("Burning", true, false) as JamCar
	_check(car2 != null and car2.lights_on() and radio != null and radio.lights_on(),
			"headlights on in the jam now it's dark (a dying one, the radio car)")
	_check(burning != null and burning.fire != null and burning.fire.is_lit(), "a car burning")
	var horde := area.get_node_or_null("Hordes/Horde_bypass")
	_check(horde != null and horde.members.size() == 7, "the first horde: seven (%d)" % (horde.members.size() if horde else -1))
	_check(_layer("Camp") > 0.3, "the line's camp glows over the ridge (%.2f)" % _layer("Camp"))
	await _walk_to(3560.0)
	await _shot("96_bypass_jam")
	# Inside a car, through its open door.
	var incar := area.find_child("InCar2", true, false) as HidingSpot
	await _walk_to(incar.global_position.x)
	_check(_is_target(p, "HidingSpot"), "an open car door gets the button")
	p.reach.use()
	await _wait(0.6)
	_check(p.is_hidden(), "down in the footwell of a dead car")
	_tap("interact")
	await _wait(0.6)
	_check(not p.is_hidden(), "and out again")
	# The hard shoulder, under the bridge.
	await _walk_to(4526.0)
	p.reach.use()
	await _wait(0.6)
	_check(p.is_hidden() and p.z_index == -5, "flat to a pier in the black under the bridge")
	await _shot("97_under_the_bridge")
	_tap("interact")
	await _wait(0.6)
	_check(not p.is_hidden() and p.z_index == 0, "out from the pier")
	await _walk_to(4990.0)
	_check(area.actor("raider_body") != null and absf(area.actor("raider_body").global_position.x - 5056.0) < 4.0,
			"a dead raider by the looted van")
	await _shot("98_the_van")
	# Down the far path and back up: the field route comes out here.
	await _walk_to(5565.0)
	await _door(p, Lanes.GARDEN)
	_check(p.lane == Lanes.GARDEN, "down the far path into the field")
	await _door(p, Lanes.STREET)
	_check(p.lane == Lanes.STREET, "and back up past the jam")

	# -- (e) the countryside
	await _walk_to(6400.0)
	await _shot("99_the_lane")
	await _door(p, Lanes.GARDEN)
	_check(p.lane == Lanes.GARDEN, "through the field gate")
	await _door(p, Lanes.STREET)
	_check(p.lane == Lanes.STREET, "and back to the lane")
	await _walk_to(6720.0)
	await _until(func(): return SaveManager.last_checkpoint() == "farm", 2.0)
	_check(SaveManager.last_checkpoint() == "farm", "checkpoint farm (%s)" % SaveManager.last_checkpoint())
	var soldier := false
	for z in get_tree().get_nodes_in_group("zombies"):
		if z.skin == "zombie_line" and absf(z.global_position.x - 7300.0) < 300.0:
			soldier = true
	_check(soldier, "a turned soldier of the line in the yard")
	await _walk_to(7008.0)
	await _shot("100_farm")
	await _door(p, Lanes.INTERIOR)
	_check(p.lane == Lanes.INTERIOR, "into the farmhouse")
	var farm_safe := false
	for n in area.find_children("Safe", "", true, false):
		if n is SafeSpot and absf(n.global_position.x - (6785.0 + 214.0)) < 4.0:
			farm_safe = true
	_check(farm_safe, "the farmhouse has a safe spot upstairs")
	await _shot("101_farmhouse")
	await _walk_to(6847.0)
	await _door(p, Lanes.GARDEN)
	_check(p.lane == Lanes.GARDEN, "out of the back door into the field")
	await _walk_to(7280.0)
	await _shot("103_farm_from_the_field")
	await _walk_to(7424.0)
	await _door(p, Lanes.INTERIOR)
	_check(p.lane == Lanes.INTERIOR, "into the barn from the field")
	await _walk_to(7659.0)
	await _door(p, Lanes.STREET)
	_check(p.lane == Lanes.STREET and absf(p.global_position.x - 7476.0) < 30.0, "out of the big door into the yard")

	# -- (f) the hill
	await _walk_to(8320.0)
	await _until(func(): return SaveManager.last_checkpoint() == "hill", 2.0)
	_check(SaveManager.last_checkpoint() == "hill", "checkpoint hill (%s)" % SaveManager.last_checkpoint())
	var at_hill := p.global_position
	await _walk_to(8960.0)
	await _wait(1.0)
	_check(_layer("Valley") > 0.9 and _layer("FarNight") < 0.05 and _layer("Camp") < 0.05,
			"from the top: the valley, the far hills gone (valley %.2f far %.2f)" % [_layer("Valley"), _layer("FarNight")])
	await _shot("102_the_view")
	await _walk_to(9500.0)
	_check(p.global_position.x < 9262.0 and p.global_position.x > 9100.0, "the track ends (x=%.0f)" % p.global_position.x)

	# -- die: back at the hill, still night
	var old_main := main.get_instance_id()
	p.health.damage(999.0, "fall")
	await _until(func(): return get_tree().current_scene != null \
			and get_tree().current_scene.get_instance_id() != old_main and _player() != null, 15.0)
	await _wait(1.2)
	p = _player()
	main = get_tree().current_scene
	area = main.area
	_check(p != null and p.global_position.distance_to(at_hill) < 40.0,
			"dying brings you back to checkpoint hill (%s)" % (str(p.global_position) if p else "no player"))
	_check(TimeOfDay.current == "night" and _dark_is("night"), "and it's still night")
	Engine.time_scale = 1.0
	_finish()


## The level's parts, chunk by chunk (most aren't loaded): every door has a
## partner, the hides and checkpoints are there.
func _level() -> void:
	var pairs := {}
	var kinds := {}
	var checkpoints := []
	var cars := 0
	for i in area.chunk_count:
		var chunk := (load(area.chunk_path(i)) as PackedScene).instantiate()
		for n in chunk.find_children("*", "", true, false):
			if n is LaneDoor and n.pair_id != "":
				pairs[n.pair_id] = pairs.get(n.pair_id, 0) + 1
			elif n is HouseSection:
				for k in [n.front_pair, n.back_pair]:
					if k != "":
						pairs[k] = pairs.get(k, 0) + 1
			elif n is HidingSpot:
				kinds[n.kind] = kinds.get(n.kind, 0) + 1
			elif n is Checkpoint:
				checkpoints.append(n.id)
			elif n is JamCar:
				cars += 1
		chunk.free()
	var odd := pairs.keys().filter(func(k): return pairs[k] != 2)
	_check(pairs.size() == 12 and odd.is_empty(), "every way through has two ends (%d pairs, odd %s)" % [pairs.size(), odd])
	_check(kinds.get("in_car", 0) == 5 and kinds.get("car", 0) == 6 and kinds.get("pier", 0) == 2
			and kinds.get("bales", 0) == 3, "hides: in cars, behind cars, piers, bales (%s)" % kinds)
	checkpoints.sort()
	_check(checkpoints == ["a", "a_back", "farm", "hill", "jam"], "the hidden checkpoints (%s)" % [checkpoints])
	_check(cars == 10, "the jam: ten cars (%d)" % cars)


## Use the door in reach and wait to come out in `lane`.
func _door(p: Player, lane: int) -> void:
	p.reach.use()
	await _until(func(): return p.lane == lane, 3.0)
	await _wait(0.4)


func _dark_is(phase: String) -> bool:
	var c := (area.get_node("Darkness") as CanvasModulate).color
	return c.is_equal_approx(TimeOfDay.DARKNESS[phase])


## How much of a backdrop layer shows on the street (its alpha, 0 if hidden).
func _layer(layer_name: String) -> float:
	var l := area.get_node_or_null("Street" + layer_name) as CanvasItem
	return l.modulate.a if l != null and l.visible else 0.0


## Keep the dead still: this walk is about the ways through.
func _calm_zombies() -> void:
	if calm:
		for z in get_tree().get_nodes_in_group("zombies"):
			z.scripted = true


## Walk (or sneak) to x with real input. Stops when there, or stuck.
func _walk_to(x: float, sneak := false, timeout := 60.0) -> void:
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
