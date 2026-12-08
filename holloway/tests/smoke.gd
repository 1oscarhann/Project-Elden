extends Node
## Phase 1 smoke test: plays the real game and checks each system, taking
## screenshots on the way. Run it with a window (screenshots need rendering):
##     godot --path . res://tests/smoke.tscn
## Headless it still runs every check (no screenshots):
##     godot --headless --path . res://tests/smoke.tscn
## Screenshots go to docs/screens/ (2x, nearest). Exit code = failures.

const SHOTS := "res://docs/screens/"

var results: Array[String] = []
var fails := 0
var headless := DisplayServer.get_name() == "headless"


var is_driver := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not is_driver:
		# The scene itself gets freed by the first scene change: the actual
		# test runs in a copy living at the root.
		var d: Node = (get_script() as GDScript).new()
		d.is_driver = true
		d.name = "SmokeDriver"
		get_tree().root.add_child.call_deferred(d)
		return
	_run.call_deferred()


func _run() -> void:
	await _frames(2)
	SaveManager.delete_all()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
	# -- the title screen reads its name from data/names.json
	get_tree().change_scene_to_file("res://scenes/title/title.tscn")
	await _wait(0.6)
	var titled := false
	for l in get_tree().current_scene.find_children("*", "Label", true, false):
		titled = titled or (l as Label).text == Names.of("game")
	_check(titled and Names.of("game") == "hold my hand", "the title screen says '%s'" % Names.of("game"))
	_check(Names.fill("this is {military}.") == "this is the line.", "names fill into text")
	await _shot("00_title_screen")
	SaveManager.new_game()
	await _wait(2.0)
	await _shot("01_title_card")
	var main := get_tree().current_scene
	_check(main != null and main.name == "Main", "main scene loaded")
	await _wait(4.5)
	var p := _player()
	_check(p != null, "player spawned")
	if p == null:
		return _finish()
	_check(p.control, "control returns after the title card")
	_check(SaveManager.has_save("auto"), "auto-save at chapter start")
	await _wait(1.6)
	_check(CaptionManager.is_busy(), "intro captions playing")
	var cap: CaptionDisplay = main.get_node("UI/Captions")
	await _wait(0.4)
	_check(cap.current_text().begins_with("???:"), "first speaker is '???' (got '%s')" % cap.current_text())
	await _shot("02_street_start")

	# -- walking + footstep noise
	NoiseManager.recent.clear()
	Input.action_press("move_right")
	await _wait(1.0)
	Input.action_release("move_right")
	_check(p.global_position.x > 130.0, "walks right (x=%.0f)" % p.global_position.x)
	_check(_noise_kinds().has("step_walk"), "walking makes step noise")
	NoiseManager.recent.clear()
	Input.action_press("crouch")
	Input.action_press("move_right")
	await _wait(1.0)
	Input.action_release("move_right")
	Input.action_release("crouch")
	await _wait(0.2)
	_check(not _noise_kinds().has("step_walk") and _noise_kinds().has("step_sneak"), "sneaking is quiet")

	# -- the street, by the houses
	CaptionManager.clear()
	p.teleport(Vector2(1010, 0))
	var z := _zombie()
	_check(z != null, "zombie streamed in with its chunk")
	if z == null:
		return _finish()
	z.place(Vector2(1500, 0))
	z.set_facing(1)
	await _wait(1.2)
	await _shot("03_street_terrace")

	# -- noise pulls it: a bottle smashing near it
	_reset_zombie(z, Vector2(1500, 0))
	p.teleport(Vector2(700, 0))
	await _wait(0.3)
	NoiseManager.make(Vector2(1400, 0), "glass")
	await _wait(0.2)
	_check(z.brain.state in [ZombieBrain.S.ALERTED, ZombieBrain.S.SEARCH], "glass alerts it (%s)" % z.brain.state_name())
	await _wait(1.5)
	_check(z.brain.state == ZombieBrain.S.SEARCH, "then it goes to look (%s)" % z.brain.state_name())
	await _wait(4.0)
	_check(absf(z.global_position.x - 1400.0) < 60.0, "it walks to the noise (x=%.0f)" % z.global_position.x)

	# -- a noise in another lane is muffled: much shorter reach
	var n := {"pos": Vector2(1400, -2000), "radius": 200.0, "lane": Lanes.INTERIOR}
	_check(NoiseManager.loudness_at(n, Vector2(1400, 0)) > 0.0 and NoiseManager.loudness_at(n, Vector2(1300, 0)) == 0.0,
			"noise through a wall carries 40%")

	# -- sight: stand in front of it under a light -> chase -> grab -> struggle
	_reset_zombie(z, Vector2(1640, 0))
	z.set_facing(-1)
	p.teleport(Vector2(1600, 0))
	p.set_facing(1)
	await _until(func(): return z.is_hunting(), 2.0)
	_check(z.is_hunting(), "it sees the player and comes (%s)" % z.brain.state_name())
	await _until(func(): return p.state == Player.State.GRABBED, 3.0)
	_check(p.state == Player.State.GRABBED, "it grabs the player")
	await _shot("04_grabbed")
	for i in PlayerHealth.STRUGGLE_PRESSES:
		_tap("attack")
		await _wait(0.08)
	await _wait(0.1)
	_check(p.state == Player.State.NORMAL and z.brain.state == ZombieBrain.S.STAGGER, "struggle shoves it off")

	# -- melee: three hits kill
	_reset_zombie(z, Vector2(1622, 0))
	z.set_facing(-1)
	p.teleport(Vector2(1606, 0))
	p.set_facing(1)
	for i in 3:
		await _wait(0.1)
		_tap("attack")
		await _wait(0.65)
	_check(z.dead, "three pipe hits kill it (hp %d)" % z.hp)
	# bring it back for the rest
	z.dead = false
	z.hp = Zombie.MAX_HP
	z.set_collision_layer_value(4, true)
	_reset_zombie(z, Vector2(1900, 0))

	# -- hiding: behind the car, it walks past
	p.teleport(Vector2(880, 0))
	await _wait(0.2)
	p.reach.use()
	await _wait(0.2)
	_check(p.is_hidden(), "hides behind the car")
	_reset_zombie(z, Vector2(960, 0))
	z.set_facing(-1)
	await _wait(1.0)
	_check(not z.senses.sees and not z.is_hunting(), "hidden and quiet: it can't see the player")
	await _shot("05_hidden_car")
	_tap("interact")
	await _wait(0.2)
	_check(not p.is_hidden(), "comes back out")
	_reset_zombie(z, Vector2(1900, 0))

	# -- throwing: a bottle smashes and makes glass noise
	p.teleport(Vector2(1100, 0))
	p.set_facing(1)
	p.thrower.held = "bottle"
	NoiseManager.recent.clear()
	_press("aim", true)
	await _wait(0.35)
	await _shot("06_aiming")
	_press("aim", false)
	await _wait(1.6)
	_check(_noise_kinds().has("glass"), "thrown bottle smashes (glass noise)")
	_check(p.thrower.held == "", "the bottle's gone from the hand")

	# -- pick up: the bottle by the boarded house
	p.teleport(Vector2(1150, 0))
	await _wait(0.2)
	p.reach.use()
	_check(p.thrower.held == "bottle", "picks up a bottle")

	# -- the front door of No. 14 -> inside
	p.teleport(Vector2(1295, 0))
	await _wait(0.2)
	p.reach.use()
	await _wait(0.8)
	_check(p.lane == Lanes.INTERIOR, "front door leads inside (lane %s)" % Lanes.lane_name(p.lane))
	await _wait(1.4)
	await _shot("07_inside_no14")
	# The TV: the ??? on the megaphone gets a name.
	p.teleport(Vector2(1392, -2000))
	await _until(func(): return CaptionManager.speaker_name("megaphone") == Names.of("villain"), 20.0)
	_check(CaptionManager.speaker_name("megaphone") == Names.of("villain"), "the tv names the ??? voice")
	await _wait(0.5)
	await _shot("07b_tv_caption")

	# -- stairs up to Jamie's room
	p.teleport(Vector2(1276, -2000))
	await _wait(0.2)
	_tap("move_up")
	await _wait(0.1)
	_check(p.state == Player.State.CLIMBING, "gets on the stairs")
	Input.action_press("move_up")
	await _wait(3.0)
	Input.action_release("move_up")
	_check(absf(p.global_position.y - -2080.0) < 4.0, "climbs to the first floor (y=%.0f)" % p.global_position.y)

	# -- cellar ladder from the kitchen hatch
	p.teleport(Vector2(1440, -2000))
	await _wait(0.3)
	_tap("move_down")
	await _wait(0.1)
	Input.action_press("move_down")
	await _wait(2.5)
	Input.action_release("move_down")
	_check(p.global_position.y > -1935.0, "climbs down the cellar ladder (y=%.0f)" % p.global_position.y)

	# -- the safe spot, manual save, load
	_reset_zombie(z, Vector2(1900, 0))
	p.teleport(Vector2(1351, -2080))
	await _wait(0.4)
	_check(SaveManager.can_manual_save(), "Jamie's room is a safe spot")
	_check(SaveManager.save("manual"), "manual save")
	var saved_at := p.global_position
	p.thrower.held = ""
	p.teleport(Vector2(400, 0))
	await _wait(0.2)
	SaveManager.load_slot("manual")
	await _wait(1.5)
	p = _player()
	_check(p != null and p.global_position.distance_to(saved_at) < 4.0, "load puts the player back (%s)" % [p.global_position if p else "none"])
	_check(p != null and p.thrower.held == "bottle", "load keeps what was held")
	_check(ChapterManager.has_flag("home"), "story flags survive the load")
	_check(CaptionManager.speaker_name("megaphone") == Names.of("villain"), "the rename survives the load (%s)" % CaptionManager.speaker_name("megaphone"))

	# -- the gardens: vault, shed roof, wall top
	z = _zombie()
	if z:
		_reset_zombie(z, Vector2(1900, 0))
	p.teleport(Vector2(780, -1000))
	await _wait(0.6)
	await _shot("08_gardens")
	p.teleport(Vector2(796, -1000))
	p.set_facing(1)
	await _wait(0.2)
	_tap("jump")
	await _wait(0.8)
	_check(p.global_position.x > 812.0, "vaults the fence (x=%.0f)" % p.global_position.x)
	p.teleport(Vector2(936, -1000))
	await _wait(0.2)
	_tap("jump")
	await _wait(0.9)
	_check(absf(p.global_position.y - -1058.0) < 3.0, "pulls up onto the shed roof (y=%.0f)" % p.global_position.y)
	p.teleport(Vector2(1020, -1058))
	await _wait(0.2)
	_tap("jump")
	await _wait(0.9)
	_check(absf(p.global_position.y - -1084.0) < 3.0, "and onto the wall top (y=%.0f)" % p.global_position.y)
	await _shot("09_wall_top")

	# -- the back door of 14
	p.teleport(Vector2(1461, -1000))
	await _wait(0.2)
	p.reach.use()
	await _wait(0.8)
	_check(p.lane == Lanes.INTERIOR, "back door leads into the kitchen")

	# -- the street's light pools and clutter
	var in_pool := LightSense.at(get_tree(), Vector2(722, 0))
	var between := LightSense.at(get_tree(), Vector2(428, 0))
	_check(in_pool > 0.6 and between < 0.25, "a streetlight pool lights you (%.2f), between pools it's dark (%.2f)" % [in_pool, between])
	p.teleport(Vector2(428, 0))
	await _wait(0.4)
	await _shot("11_sofa_between_pools")
	p.reach.use()
	await _wait(0.3)
	_check(p.is_hidden() and p.visual.anim == "huddle", "huddles down behind the dumped sofa (%s)" % p.visual.anim)
	await _shot("12_hidden_sofa")
	_tap("interact")
	await _wait(0.2)
	p.teleport(Vector2(1197, 0))
	await _wait(0.3)
	p.reach.use()
	await _wait(0.3)
	_check(p.is_hidden() and p.hide.spot.kind == "mattress", "squeezes in behind the mattress")
	_tap("interact")
	await _wait(0.2)
	p.teleport(Vector2(2010, 0))
	await _wait(0.4)
	await _shot("13_bus_stop_tape")

	# -- debug view, back on the street, it chasing
	p.teleport(Vector2(1700, 0))
	z = _zombie()
	if z:
		_reset_zombie(z, Vector2(1760, 0))
		z.set_facing(-1)
	var dbg := get_tree().current_scene.get_node("World/DebugDraw")
	dbg.on = true
	NoiseManager.make(Vector2(1700, 0), "step_sprint")
	await _wait(1.0)
	await _shot("10_debug_view")
	dbg.on = false
	_finish()


# ------------------------------------------------------------------ helpers

func _check(ok: bool, what: String) -> void:
	results.append(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1
	print(("PASS  " if ok else "FAIL  ") + what)


func _finish() -> void:
	print("\n".join(["", "---- smoke: %d checks, %d failed ----" % [results.size(), fails]]))
	get_tree().quit(fails)


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _zombie() -> Zombie:
	return get_tree().get_first_node_in_group("zombies") as Zombie


func _reset_zombie(z: Zombie, pos: Vector2) -> void:
	z.place(pos)
	z.home = pos
	z.senses.awareness = 0.0
	z.senses.knows_spot = null
	z.nav.cancel()
	z.brain._release()
	z.brain._enter(ZombieBrain.S.IDLE)
	z.brain._wait = 99.0


func _noise_kinds() -> Array:
	return NoiseManager.recent.map(func(n): return n.kind)


func _press(action: String, down: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = down
	Input.parse_input_event(ev)
	if down:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _tap(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)


## Wait until cond() is true (or timeout seconds pass).
func _until(cond: Callable, timeout: float) -> void:
	var t := 0.0
	while t < timeout and not cond.call():
		await get_tree().physics_frame
		t += get_physics_process_delta_time()


func _wait(t: float) -> void:
	await get_tree().create_timer(t, true, true).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	if headless:
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
	img.save_png(ProjectSettings.globalize_path(SHOTS + shot_name + ".png"))
	print("shot ", shot_name)
