extends "res://tests/smoke.gd"
## Phase 4.1: the line's soldiers on their own (SoldierBrain / SoldierSenses,
## the torch, the barks, getting shot, shooting the dead, the alarm, the
## searchlight, saves). In the sandbox, with everything spawned at runtime:
## the sandbox's layout stays frozen.
##     godot --path . res://tests/line.tscn            (with screenshots)
##     godot --headless --path . res://tests/line.tscn
##
## The sandbox street is dark from about x 1950 to 2450 (the streetlight at
## 2150 is out), with a car to hide behind at 2320. The streetlight at 1660
## lights 1420..1900: that's where the dead get shot. Chunks only load one
## either side of you, so everything happens east of 1536, and when you're
## meant to be out of it you wait behind the car at 1560 (`_away`).

const SOLDIER := preload("res://scenes/soldier/soldier.tscn")
const ZOMBIE := preload("res://scenes/zombie/zombie.tscn")

var area: Area
var main: Node
var death_cause := ""


func _init() -> void:
	suite = "line"


func _run() -> void:
	await _frames(2)
	SaveManager.delete_all()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
	SequencePlayer.disabled = true
	SaveManager.new_game("sandbox")
	await _wait(6.6)
	var p := await _fresh()
	if p == null:
		_check(false, "the sandbox loads")
		return _finish()

	# -- a patrol walks its route --------------------------------------------
	await _away(p)
	var a := _spawn("PatrolA", 2000.0, [2000.0, 2200.0], 1)
	await _wait(0.3)
	_check(a.brain.state == SoldierBrain.S.PATROL and a.torch_is_on() and a.stance == "ready",
			"a soldier with a route patrols it, torch on, rifle at the ready (%s, %s)" % [a.brain.state_name(), a.stance])
	# A shot of him on his first leg (before the bus shelter, which stands in
	# front of him).
	await _until(func(): return a.global_position.x > 2035.0, 7.0)
	await _frame(Vector2(a.global_position.x + 45.0, 0), 3)
	await _shot("line_01_patrol_torch")
	await _unframe()
	var off_route := false
	var far := 0.0
	var t := 0.0
	while t < 13.0 and far < 2195.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		far = maxf(far, a.global_position.x)
		off_route = off_route or a.brain.state != SoldierBrain.S.PATROL
	_check(far >= 2195.0, "he walks to the end of his route (x=%.0f)" % far)
	await _until(func(): return a.global_position.x < 2120.0, 9.0)
	_check(a.global_position.x < 2120.0 and not off_route, "and back again (x=%.0f)" % a.global_position.x)
	a.queue_free()

	# -- the torch lights you (only in front of him) ------------------------
	var tr := _spawn("TorchT", 2050.0, [], 1)
	tr.scripted = true
	await _out(p)
	p.teleport(Vector2(2150, 0))
	await _wait(0.3)
	var eye := p.global_position + Vector2(0, -16)
	var lit_on := LightSense.at(get_tree(), eye)
	var lit_behind := LightSense.at(get_tree(), Vector2(1950, -16))
	tr.set_torch(false)
	await _wait(0.1)
	var lit_off := LightSense.at(get_tree(), eye)
	_check(lit_off < 0.45 and lit_on > lit_off + 0.2,
			"his torch lights you up (lit %.2f in it, %.2f with it off)" % [lit_on, lit_off])
	_check(lit_behind < lit_off + 0.05, "but only in front of him (%.2f behind him)" % lit_behind)
	tr.queue_free()
	await _zoom(1)

	# -- a glimpse: suspicious, he searches; you hide, he loses you ---------
	var g := _spawn("GlimpseG", 2000.0, [], 1, false)
	g.post_turn = 0.0
	await _out(p)
	p.teleport(Vector2(2090, 0))
	CaptionManager.clear()
	SoldierBarks.reset()
	await _until(func(): return g.brain.state == SoldierBrain.S.SUSPICIOUS, 3.0)
	_check(g.brain.state == SoldierBrain.S.SUSPICIOUS and g.senses.awareness < 1.0,
			"a glimpse in the dark makes him suspicious (%s, %.2f)" % [g.brain.state_name(), g.senses.awareness])
	_check(SoldierBarks.last_said[0] == "suspicious", "'%s'" % SoldierBarks.last_said[1])
	await _frame(Vector2(2045, 0), 3, true)
	await _shot("line_02_suspicious")
	await _unframe()
	p.teleport(Vector2(2320, 0))
	await _wait(0.25)
	p.reach.use()
	await _wait(0.2)
	_check(p.is_hidden() and g.senses.knows_spot == null, "you get behind a car he didn't see you get behind")
	await _until(func(): return g.brain.state == SoldierBrain.S.SEARCH, 2.5)
	_check(g.brain.state == SoldierBrain.S.SEARCH and absf(g.brain.target.x - 2090.0) < 30.0,
			"he goes to look where he saw you (%s, x %.0f)" % [g.brain.state_name(), g.brain.target.x])
	var reached := 0.0
	t = 0.0
	while t < 16.0 and g.brain.state != SoldierBrain.S.POST:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		reached = maxf(reached, g.global_position.x)
		if g.brain.state == SoldierBrain.S.ALERT:
			break
	_check(reached > 2075.0, "he walks over (x=%.0f)" % reached)
	_check(g.brain.state == SoldierBrain.S.POST and not g.is_hunting() and p.is_hidden(),
			"finds nothing, and goes back to his post (%s)" % g.brain.state_name())
	_tap("interact")
	await _wait(0.2)
	g.queue_free()

	# -- he sees you: the shout, the aim, the shot --------------------------
	var s := _spawn("SeesS", 2000.0, [], 1)
	s.post_turn = 0.0
	CaptionManager.clear()
	SoldierBarks.reset()
	NoiseManager.recent.clear()
	p.teleport(Vector2(2120, 0))
	await _until(func(): return s.brain.state == SoldierBrain.S.ALERT, 4.0)
	_check(s.brain.state == SoldierBrain.S.ALERT and s.is_hunting(), "standing in his torch, he sees you (%s)" % s.brain.state_name())
	_check(_noise_kinds().has("shout") and SoldierBarks.last_said[0] == "alert",
			"he shouts ('%s')" % SoldierBarks.last_said[1])
	_check(SaveManager.in_danger(), "a gun on you is danger (no checkpoint saves now)")
	var cap: CaptionDisplay = main.get_node("UI/Captions")
	await _wait(0.3)
	_check(cap.current_text().ends_with(SoldierBarks.last_said[1]),
			"the shout's on screen now, not queued behind his last bark ('%s')" % cap.current_text())
	await _wait(0.1)
	_check(not p.is_dead() and s.pose == "aim", "he aims first: a beat to break his line of sight")
	await _frame(Vector2(2060, 0), 3, true)
	await _shot("line_03_aim")
	get_tree().call_group("camera", "release_focus")
	await _until(func(): return p.is_dead(), 2.0)
	_check(p.is_dead() and death_cause == "shot" and _noise_kinds().has("gunshot"),
			"then he fires, and you're shot (%s)" % death_cause)
	var ui = main.get_node("UI")
	await _wait(0.1)
	_check(ui._fade.modulate.a > 0.99, "a hard cut to black")
	await _wait(1.8)
	_check(ui._death.text == "they didn't ask.", "'%s'" % ui._death.text)
	p = await _back_from_death()
	if p == null:
		return _finish()

	# -- he watches you hide, and finds you ----------------------------------
	var w := _spawn("WatchW", 2220.0, [], 1)
	w.post_turn = 0.0
	p.teleport(Vector2(2320, 0))
	await _until(func(): return w.senses.sees, 2.0)
	p.reach.use()
	await _wait(0.1)
	_check(p.is_hidden() and w.senses.knows_spot != null, "he watched you get behind the car")
	var pulled := false
	t = 0.0
	while t < 6.0 and not p.is_dead():
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		pulled = pulled or (not p.is_hidden() and not p.is_dead())
	_check(pulled and p.is_dead() and death_cause == "shot", "he walks over, pulls you out, and that's it")
	await _wait(2.0)
	p = await _back_from_death()
	if p == null:
		return _finish()

	# -- a bottle pulls him off his route ------------------------------------
	var b := _spawn("BottleB", 2060.0, [2060.0, 2100.0], 1)
	p.teleport(Vector2(1840, 0))
	p.set_facing(1)
	p.thrower.held = "bottle"
	await _wait(0.4)
	NoiseManager.recent.clear()
	_press("aim", true)
	await _wait(0.35)
	_press("aim", false)
	await _until(func(): return _noise_kinds().has("glass"), 3.0)
	var smash := Vector2.ZERO
	for n in NoiseManager.recent:
		if n.kind == "glass":
			smash = n.pos
	_check(smash != Vector2.ZERO, "the bottle smashes (x=%.0f)" % smash.x)
	await _away(p)
	await _until(func(): return b.brain.state in [SoldierBrain.S.SUSPICIOUS, SoldierBrain.S.SEARCH], 1.5)
	_check(b.brain.state in [SoldierBrain.S.SUSPICIOUS, SoldierBrain.S.SEARCH] and absf(b.brain.target.x - smash.x) < 20.0,
			"he hears it and turns to it (%s)" % b.brain.state_name())
	await _until(func(): return absf(b.global_position.x - smash.x) < 12.0, 8.0)
	_check(absf(b.global_position.x - smash.x) < 12.0 and smash.x < 2040.0,
			"he leaves his route to look (x=%.0f, his route 2060..2100)" % b.global_position.x)
	await _until(func(): return b.brain.state == SoldierBrain.S.PATROL, 18.0)
	_check(b.brain.state == SoldierBrain.S.PATROL, "nothing there: back to his round (%s)" % b.brain.state_name())
	b.queue_free()

	# -- he shoots one of the dead, and the gunshot pulls more ---------------
	await _away(p)
	var pryce := _pryce()
	_reset_zombie(pryce, Vector2(1660, 0))
	pryce.scripted = false
	area.streamer.prime(2560.0)
	var far_z := ZOMBIE.instantiate() as Zombie
	far_z.name = "FarZ"
	far_z.persist_id = "far_z"
	far_z.position = Vector2(2560, 0)
	area.add_child(far_z)
	await _wait(0.2)
	_reset_zombie(far_z, Vector2(2560, 0))
	far_z.set_facing(1)
	var e := _spawn("EngageE", 1820.0, [], -1)
	e.post_turn = 0.0
	NoiseManager.recent.clear()
	await _until(func(): return e.brain.state == SoldierBrain.S.ENGAGE, 2.0)
	_check(e.brain.state == SoldierBrain.S.ENGAGE, "he sees one of the dead under the streetlight (%s)" % e.brain.state_name())
	get_tree().call_group("camera", "focus_on", Vector2(1740, 0))
	await _zoom(2)
	await _wait(0.15)
	await _until(func(): return pryce.dead, 3.0)
	_check(pryce.dead and _noise_kinds().has("gunshot"), "and shoots it: one shot")
	await _wait(0.1)
	await _shot("line_06_engage_shot")
	get_tree().call_group("camera", "release_focus")
	await _zoom(1)
	await _wait(0.2)
	_check(far_z.brain.state == ZombieBrain.S.SEARCH and far_z.brain.is_rushing(),
			"the gunshot brings another, at a run (%s)" % far_z.brain.state_name())
	await _until(func(): return e.brain.state in [SoldierBrain.S.POST, SoldierBrain.S.RETURN, SoldierBrain.S.ENGAGE] \
			and e.brain.state != SoldierBrain.S.ENGAGE, 4.0)
	_check(e.brain.state in [SoldierBrain.S.POST, SoldierBrain.S.RETURN], "then he's back on his post (%s)" % e.brain.state_name())
	e.queue_free()
	far_z.queue_free()
	pryce.scripted = true

	# -- the searchlight raises the alarm; it calms down again --------------
	var alarm := CampAlarm.new()
	alarm.name = "Alarm"
	alarm.calm_time = 4.0
	alarm.position = Vector2(2100, -60)
	area.add_child(alarm)
	var flood := Floodlight.new()
	flood.name = "TestFlood"
	flood.on = false
	flood.position = Vector2(1990, 0)
	area.add_child(flood)
	var sl := Searchlight.new()
	sl.name = "Searchlight"
	sl.position = Vector2(2200, -170)
	sl.drop = 170.0
	sl.sweep_from = -120.0
	sl.sweep_to = 120.0
	sl.period = 5.0
	area.add_child(sl)
	var m := _spawn("MateM", 1980.0, [], -1)
	m.post_turn = 0.0
	await _out(p)
	p.teleport(Vector2(2250, 0))
	CaptionManager.clear()
	SoldierBarks.reset()
	NoiseManager.recent.clear()
	await _until(func(): return sl.seen > 0.0, 6.0)
	_check(sl.seen > 0.0 and not alarm.active, "the searchlight's beam comes over you")
	await _zoom(2)
	await _shot("line_07_searchlight")
	await _until(func(): return alarm.active, 2.0)
	var spotted_after := sl.seen
	_check(alarm.active and sl.tracking, "%.1f s in it, and it's the alarm (the light stays on you)" % spotted_after)
	# Into the car before the mate gets a look at you.
	p.teleport(Vector2(2320, 0))
	await _wait(0.12)
	p.reach.use()
	await _wait(0.2)
	_check(p.is_hidden(), "you get behind the car")
	_check(flood.on and SoldierBarks.last_said[0] == "searchlight", "the floods come on ('%s')" % SoldierBarks.last_said[1])
	_check(m.brain.state == SoldierBrain.S.SEARCH and m.brain.is_on_edge() and absf(m.brain.target.x - 2250.0) < 40.0,
			"and his mate runs to where you were (%s, x %.0f)" % [m.brain.state_name(), m.brain.target.x])
	await _wait(0.8)
	_check(_noise_kinds().has("siren") and SaveManager.in_danger(), "the siren goes (the dead hear it; no saves)")
	await _until(func(): return not alarm.active, 10.0)
	_check(not alarm.active and not flood.on, "nothing more: it calms down, the floods go off")
	await _until(func(): return not sl.tracking, 3.0)
	_check(not sl.tracking, "the light goes back to sweeping")
	await _until(func(): return p.is_dead() or m.brain.state == SoldierBrain.S.POST, 10.0)
	_check(m.brain.state == SoldierBrain.S.POST and absf(m.global_position.x - 1980.0) < 10.0,
			"and he goes back to his post (%s)" % m.brain.state_name())
	_tap("interact")
	await _wait(0.2)
	await _zoom(1)
	for n in [m, sl, flood, alarm]:
		n.queue_free()

	# -- saves keep his place and state -------------------------------------
	await _away(p)
	var v := _spawn("SaveV", 2000.0, [2000.0, 2200.0], 1)
	v.persist_id = "test_v"
	await _wait(1.5)
	v.brain.search(Vector2(2400, 0))
	await _wait(0.5)
	var at := v.global_position
	var d = JSON.parse_string(JSON.stringify(area.collect_persist()))
	_check(d is Dictionary and d.has(Area.id_key("test_v")), "he's in the save")
	v.place(Vector2(1000, 0))
	v.brain._enter(SoldierBrain.S.POST)
	v.set_torch(false)
	area.apply_persist(d)
	await _wait(0.05)
	_check(v.global_position.distance_to(at) < 3.0 and v.brain.state == SoldierBrain.S.SEARCH
			and absf(v.brain.target.x - 2400.0) < 1.0 and v.torch_is_on(),
			"a load puts him back, still searching (%s at x %.0f)" % [v.brain.state_name(), v.global_position.x])
	v.queue_free()

	# -- F8: a soldier, ahead of you -----------------------------------------
	await _out(p)
	p.teleport(Vector2(1990, 0))
	p.set_facing(1)
	var ev := InputEventKey.new()
	ev.keycode = KEY_F8
	ev.pressed = true
	Input.parse_input_event(ev)
	await _wait(0.2)
	var dbg := area.get_node_or_null("DebugSoldier1") as Soldier
	_check(dbg != null and dbg.route.size() == 2 and dbg.global_position.x > p.global_position.x,
			"F8 puts a patrolling soldier ahead of you")
	_finish()


# ------------------------------------------------------------------ helpers

## Main, the area and the player after a (re)load; the sandbox's own zombie
## parked out of the way (a scene "has" it, so soldiers leave it be).
func _fresh() -> Player:
	main = get_tree().current_scene
	var p := _player()
	if main == null or p == null:
		return null
	area = main.area
	death_cause = ""
	p.died.connect(func(cause: String): death_cause = cause)
	var z := _pryce()
	if z != null:
		_reset_zombie(z, Vector2(1450, 0))
		z.scripted = true
	return p


## Through the death card and back at the last save.
func _back_from_death() -> Player:
	await _until(func(): return _player() != null and not _player().is_dead() \
			and get_tree().current_scene != main, 9.0)
	await _wait(1.0)
	var p := await _fresh()
	_check(p != null and not p.is_dead() and p.control, "back at the last save")
	return p


## Out of the way: hidden behind the car at 1560 (chunks 1..3 stay loaded).
func _away(p: Player) -> void:
	await _out(p)
	p.teleport(Vector2(1560, 0))
	await _wait(0.1)
	p.reach.use()
	await _wait(0.1)


## Out of hiding, wherever you are.
func _out(p: Player) -> void:
	if p.is_hidden():
		_tap("interact")
		await _wait(0.15)


func _pryce() -> Zombie:
	for z in get_tree().get_nodes_in_group("zombies"):
		if (z as Zombie).persist_id == "pryce":
			return z
	return _zombie()


func _spawn(n: String, x: float, route: Array, facing: int, torch := true) -> Soldier:
	area.streamer.prime(x)
	var s := SOLDIER.instantiate() as Soldier
	s.name = n
	s.route = PackedFloat32Array(route)
	s.start_facing = facing
	s.torch_on = torch
	s.position = Vector2(x, 0)
	area.add_child(s)
	return s


## The camera on a point, at a zoom (a screenshot of two people).
func _frame(at: Vector2, z: int, keep_caption := false) -> void:
	if not keep_caption:
		CaptionManager.clear()
	get_tree().call_group("camera", "focus_on", at)
	await _zoom(z)


func _unframe() -> void:
	get_tree().call_group("camera", "release_focus")
	await _zoom(0)


func _zoom(z: int) -> void:
	get_tree().call_group("camera", "set_scene_zoom", z)
	get_tree().call_group("camera", "snap")
	await _wait(0.1)
