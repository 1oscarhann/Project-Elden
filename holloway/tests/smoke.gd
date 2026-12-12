extends Node
## Phase 1 smoke test: plays the real game and checks each system, taking
## screenshots on the way. Run it with a window (screenshots need rendering):
##     godot --path . res://tests/smoke.tscn
## Headless it still runs every check (no screenshots):
##     godot --headless --path . res://tests/smoke.tscn
## Screenshots go to docs/screens/ (2x, nearest). Exit code = failures.
## It plays the hidden "sandbox" chapter (areas/sandbox: Phase 1's layout,
## frozen), so the story can change without moving the test. Other suites
## (tests/walk.gd) extend this one for its helpers.

const SHOTS := "res://docs/screens/"

var results: Array[String] = []
var fails := 0
var headless := DisplayServer.get_name() == "headless"
## The name the summary line prints.
var suite := "smoke"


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
	SaveManager.new_game("sandbox")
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

	# -- Jamie: following, hand in hand, hiding together, doors, stairs, fences
	p = await _companion(p)
	# -- a scripted scene: control locked and back, Jamie driven, a cut, a card
	await _sequence(p)
	# -- the line: soldiers, Marsh, the truck, a gunshot every zombie hears
	await _the_line(p)
	# -- Marsh's close-up: a 1x drawing lit in bands from three angles
	await _closeup()
	# -- your phone (ch2 on): mum's answerphone, its light, the battery dying
	await _phone(p)
	# -- a horde: moving as one, all turning, regrouping, streaming, saved
	await _horde(p)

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


# ---------------------------------------------------------------- phone

## Ringing mum: off before chapter two, then a whole call (rings, her
## answerphone, your message, a noise), its light making you visible in the
## dark, hanging up by moving, the call the battery dies on, the dead phone,
## and the save. At 3x (a call is 20 s).
func _phone(p: Player) -> void:
	var main := get_tree().current_scene
	var ph := p.phone
	var cap: CaptionDisplay = main.get_node("UI/Captions")
	var said: Array[String] = []
	var rec := func(_sid: String, sname: String, _c: Color, text: String, _d: float) -> void:
		said.append("%s: %s" % [sname, text])
	CaptionManager.line_shown.connect(rec)
	CaptionManager.clear()
	var why := [""]
	ph.put_away.connect(func(r: String) -> void: why[0] = r)
	var z := _zombie()
	p.teleport(Vector2(428, 0))
	p.set_facing(1)
	if z:
		_reset_zombie(z, Vector2(428 + 86, 0))
		z.set_facing(-1)
	await _wait(0.6)
	_check(ChapterManager.has_flag("phone"), "the sandbox starts with the phone on (its chapter's flags)")
	ChapterManager.set_flag("phone", false)
	await _tap("phone")
	await _wait(0.2)
	_check(not ph.is_up(), "the phone does nothing before chapter two")
	var dark_aware := z.senses.awareness if z else 0.0
	var dark_sees := z.senses.sees if z else true
	var lit_before := p.lit
	await load("res://scripts/sequence/steps/phone.gd").run(main.sequences, {"on": true})
	_check(ChapterManager.has_flag("phone"), "the phone step switches it on")
	var bat0 := ph.battery
	await _tap("phone")
	await _wait(0.3)
	_check(ph.is_up() and ph.screen.state == "calling" and p.visual.anim == "phone_look",
			"lift it: the screen says calling (%s, %s)" % [ph.screen.state, p.visual.anim])
	await _wait(0.5)
	_check(p.lit > lit_before + 0.12, "its screen lights your face (%.2f -> %.2f)" % [lit_before, p.lit])
	if z:
		_check(not dark_sees and dark_aware < 0.05 and (z.senses.sees or z.senses.awareness > 0.2),
				"in the dark it can't see you at 86 px, with the phone up it can (%.2f)" % z.senses.awareness)
	await _shot("27_phone_call")
	if z:
		_reset_zombie(z, Vector2(1500, 0))
	Engine.time_scale = 3.0
	await _until(func(): return ph.up == PlayerPhone.Up.VOICEMAIL, 14.0)
	_check(ph.up == PlayerPhone.Up.VOICEMAIL and p.visual.anim == "phone", "three rings at your ear, then it picks up")
	_check(absf(bat0 - ph.battery - 4.0) < 0.3, "a call costs 4%% of the battery (%.1f%% -> %.1f%%)" % [bat0, ph.battery])
	await _until(func(): return said.any(func(l): return l.contains("leave a message")), 8.0)
	_check(said.any(func(l): return l == "mum: hi, it's me. i'm probably on shift. leave a message."),
			"her answerphone, word for word")
	NoiseManager.recent.clear()
	await _until(func(): return said.any(func(l): return l == "you: mum."), 8.0)
	await _wait(0.2)
	_check(said.any(func(l): return l == "you: mum."), "you leave a message at the beep")
	_check("voice" in _noise_kinds(), "talking into it is noise")
	await _until(func(): return not ph.is_up(), 24.0)
	_check(why[0] == "done" and ph.next_message == 2, "the call ends and you put it away (%s)" % why[0])
	# Moving hangs up, and her words go with it.
	await _tap("phone")
	await _until(func(): return said.size() > 0 and ph.up == PlayerPhone.Up.VOICEMAIL, 14.0)
	await _wait(0.6)
	_press("move_right", true)
	await _wait(0.12)
	_press("move_right", false)
	await _wait(0.2)
	_check(not ph.is_up() and why[0] == "hung_up" and not cap.current_text().begins_with("mum"),
			"moving hangs up, mid-message (%s, '%s')" % [why[0], cap.current_text()])
	_check(ph.next_message == 2, "a call you hung up on leaves no message")
	# The last of the battery: her message cuts off.
	ph.battery = PlayerPhone.FLOOR
	await _wait(0.3)
	await _tap("phone")
	await _until(func(): return said.any(func(l): return l == "mum: hi, it's me. i'm prob"), 16.0)
	_check(said.any(func(l): return l == "mum: hi, it's me. i'm prob"), "the call the battery dies on: she's cut off mid-word")
	await _until(func(): return not ph.is_up(), 8.0)
	_check(ph.dead and ph.battery == 0.0 and ChapterManager.has_flag("phone_dead") and why[0] == "dead",
			"and it's dead for good (%s)" % why[0])
	await _tap("phone")
	await _wait(0.3)
	_check(ph.is_up() and not ph.is_lit() and ph.screen.state == "dead", "a dead phone: you lift it, the screen stays black")
	await _shot("28_phone_dead")
	await _until(func(): return not ph.is_up(), 5.0)
	_check(not ph.is_up() and why[0] == "dead", "you look at it, and put it away")
	var st: Dictionary = p.save_state().get("phone", {})
	_check(bool(st.get("dead", false)) and float(st.get("battery", 1.0)) == 0.0, "the phone's in the save")
	ph.load_state({"battery": 12.0, "next": 3, "dead": false})
	_check(not ph.dead and ph.battery == 12.0 and ph.next_message == 3, "and loads back")
	Engine.time_scale = 1.0
	CaptionManager.line_shown.disconnect(rec)
	ChapterManager.set_flag("phone", false)


# ---------------------------------------------------------------- horde

## A horde of six, made here (the sandbox's layout has none): it rises round
## its anchor in its members' skins, shambles along as a pack (out of step),
## turns as one when one of them hears something, regroups after, comes
## running when one chases, goes with its ground when that streams out and
## comes back where it was (the dead stay dead), and saves.
func _horde(p: Player) -> void:
	var main := get_tree().current_scene
	var area: Area = main.area
	var pryce := _zombie()
	if pryce:
		_reset_zombie(pryce, Vector2(1400, 0))
		pryce.scripted = true
	p.teleport(Vector2(1700, 0))
	p.set_facing(1)
	await _wait(0.5)
	var h := Horde.new()
	h.horde_id = "smoke"
	h.anchor_x = 1960.0
	h.from_x = 1900.0
	h.to_x = 2600.0
	h.skins = PackedStringArray(["zombie_a", "zombie_hivis", "zombie_farm", "zombie_line", "zombie_a", "zombie_hivis"])
	area.add_child(h)
	await _wait(0.5)
	var live := h.live_members()
	_check(live.size() == 6, "a horde of six rises round its anchor (%d)" % live.size())
	var sheets := live.map(func(z): return z.visual.sheet)
	_check(sheets.has("zombie_hivis") and sheets.has("zombie_farm") and sheets.has("zombie_line"),
			"in their own skins: %s" % ", ".join(sheets))
	_check(live.all(func(z): return absf(z.global_position.x - h.anchor_x) < h.spread * 0.5 + 10.0), "a loose pack")
	_check(not live.any(func(z): return z.is_in_group("persist") or z.is_in_group("roamers")),
			"the horde owns them, not the chunks")
	if not headless:
		main.camera.focus_on(Vector2(h.anchor_x - 90.0, CinematicCamera.FRAME_Y))
		await _wait(1.2)
		await _shot("29_horde")
		main.camera.release_focus()
	Engine.time_scale = 3.0
	var a0 := h.anchor_x
	var mixed := false
	var worst := 0.0
	for i in 160:
		await _wait(0.05)
		var anims := h.live_members().map(func(z): return z.visual.anim)
		mixed = mixed or (anims.has("idle") and anims.has("shamble"))
		for m in h.members:
			var z := h.member(str(m.pid))
			if z != null:
				worst = maxf(worst, absf(z.global_position.x - (h.anchor_x + float(m.off))))
	_check(h.anchor_x > a0 + 20.0, "calm, the pack moves along its route (%.0f -> %.0f)" % [a0, h.anchor_x])
	_check(worst < Horde.SLACK + 14.0, "and keeps together (furthest from its place: %.0f px)" % worst)
	_check(mixed, "out of step: some shamble while others stop and sway")
	var first := live[0]
	first.brain.alert(first.global_position + Vector2(-70, 0))
	await _wait(0.3)
	_check(not h.calm and live.all(func(z): return z.brain.state != ZombieBrain.S.IDLE),
			"one hears something, they all turn")
	_check(live.all(func(z): return is_nan(z.drift_x)), "and each one goes to look on its own")
	if not headless:
		main.camera.focus_on(Vector2(first.global_position.x - 60.0, CinematicCamera.FRAME_Y))
		await _wait(0.5)
		await _shot("30_horde_turns")
		main.camera.release_focus()
	await _until(func(): return h.calm, 60.0)
	_check(h.calm, "they give up and form up again")
	await _wait(8.0)
	worst = 0.0
	for m in h.members:
		var z := h.member(str(m.pid))
		if z != null:
			worst = maxf(worst, absf(z.global_position.x - (h.anchor_x + float(m.off))))
	_check(worst < Horde.SLACK + 14.0, "back in their places round the anchor (%.0f px)" % worst)
	live[5].take_hit(99, 1, "test")
	_check(live[5].dead, "one of them put down")
	live[2].brain.target = p.global_position
	live[2].brain._enter(ZombieBrain.S.CHASE)
	await _wait(0.1)
	var others := h.live_members().filter(func(z): return z != live[2])
	_check(others.size() == 4 and others.all(func(z): return z.brain.is_rushing() or z.brain.state == ZombieBrain.S.CHASE),
			"one comes for you, the rest come running")
	p.teleport(Vector2(200, 0))
	await _wait(1.0)
	_check(h.live_members().is_empty() and h.member("smoke_5") == null and h.members.size() == 6,
			"walk away: their ground streams out and they go with it (the horde keeps them)")
	p.teleport(Vector2(1700, 0))
	await _until(func(): return h.live_members().size() == 5, 8.0)
	_check(h.live_members().size() == 5, "come back: they're there again (%d)" % h.live_members().size())
	var dead := h.member("smoke_5")
	_check(dead != null and dead.dead, "and the one you put down is still down")
	var st: Dictionary = JSON.parse_string(JSON.stringify(h.save_state()))
	h.load_state(st)
	await _wait(0.5)
	dead = h.member("smoke_5")
	_check(h.live_members().size() == 5 and dead != null and dead.dead, "saved and loaded: the same pack, the dead stay dead")
	Engine.time_scale = 1.0
	h.queue_free()
	if pryce:
		pryce.scripted = false
	await _wait(0.2)


# ---------------------------------------------------------------- jamie

## Returns the player (a load replaces it).
func _companion(p: Player) -> Player:
	var main := get_tree().current_scene
	var z := _zombie()
	if z:
		_reset_zombie(z, Vector2(2400, 0))
	CaptionManager.clear()
	p.teleport(Vector2(560, 0))
	p.set_facing(1)
	var j: Human = main.spawn_companion(Vector2(530, 0))
	var jb: Companion = main.brain()
	await _wait(0.3)
	_check(j != null and not j.is_in_group("player") and j.collision_layer == 0, "jamie's here: not a target, nothing collides with him")

	# Follows, hood up outside.
	Input.action_press("move_right")
	await _wait(1.6)
	Input.action_release("move_right")
	await _wait(1.2)
	var gap := p.global_position.x - j.global_position.x
	_check(gap > 10.0 and gap < 40.0, "he follows on your heels (%.0f px behind)" % gap)
	_check(j.visual.sheet == "jamie_hood", "hood up outside (%s)" % j.visual.sheet)
	await _shot("14_jamie_follows")

	# Sneak: so does he.
	NoiseManager.recent.clear()
	Input.action_press("crouch")
	Input.action_press("move_right")
	await _wait(1.4)
	_check(j.crouching and j.visual.anim.begins_with("crouch"), "you sneak, he sneaks (%s)" % j.visual.anim)
	Input.action_release("move_right")
	Input.action_release("crouch")
	var loud := NoiseManager.recent.filter(func(n): return n.source == j and str(n.kind) != "step_sneak")
	_check(loud.is_empty(), "and he's quiet about it")
	await _wait(0.8)

	# Hand in hand: [interact] on him, no sprinting, the hands meet.
	p.set_facing(-1)
	await _wait(0.1)
	p.reach.use()
	_check(jb.is_holding() and p.hand_mode, "e on him takes his hand")
	p.set_facing(1)
	Input.action_press("move_right")
	Input.action_press("sprint")
	await _wait(1.4)
	_check(not p.motor.sprinting and absf(p.velocity.x) <= PlayerMotor.WALK + 1.0, "holding hands: no sprinting (%.0f px/s)" % absf(p.velocity.x))
	_check(p.hand_joined and p.visual.anim == "hold_walk" and j.visual.anim == "hold_walk",
			"hand in hand, both in the hold pose (%s / %s)" % [p.visual.anim, j.visual.anim])
	_check(absf((p.global_position.x - j.global_position.x) - jb.hold_gap) < 1.5,
			"right behind you, the hands together (%.1f px)" % (p.global_position.x - j.global_position.x))
	await _shot("15_hand_in_hand")
	Input.action_release("sprint")
	Input.action_release("move_right")
	await _wait(0.4)

	# Hiding: behind the car (room for two), together.
	p.teleport(Vector2(880, 0))
	j.place(Vector2(866, 0))
	await _wait(0.3)
	p.reach.use()
	await _wait(1.0)
	var car: HidingSpot = p.hide.spot
	_check(p.is_hidden() and car != null and car.guest == j and jb.mode == Companion.Mode.HIDE,
			"he hides with you behind the car")
	await _shot("16_hidden_together")
	_tap("interact")
	await _wait(0.4)
	_check(car.guest == null and jb.is_holding(), "out together, still holding hands")
	# A spot with room for one: he finds his own.
	p.teleport(Vector2(1197, 0))
	j.place(Vector2(1180, 0))
	await _wait(0.3)
	p.reach.use()
	await _wait(1.5)
	_check(p.is_hidden() and p.hide.spot.capacity == 1 and p.hide.spot.guest == null and jb.spot == null and j.pose == "huddle",
			"no room behind the mattress, no other spot near: he huddles down beside you (%s)" % j.pose)
	_tap("interact")
	await _wait(0.3)

	# Through the front door: he follows a beat later, hood down inside.
	jb.set_hand(false)
	p.teleport(Vector2(1295, 0))
	j.place(Vector2(1272, 0))
	await _wait(0.3)
	p.reach.use()
	await _until(func(): return j.lane == Lanes.INTERIOR, 3.0)
	_check(j.lane == Lanes.INTERIOR, "he follows you through the door")
	await _wait(0.8)
	_check(j.visual.sheet == "jamie", "hood down indoors")
	await _shot("17_jamie_inside")

	# Up the stairs after you.
	p.teleport(Vector2(1276, -2000))
	j.place(Vector2(1252, -2000))
	await _wait(0.3)
	_tap("move_up")
	await _wait(0.1)
	Input.action_press("move_up")
	await _wait(3.0)
	Input.action_release("move_up")
	await _until(func(): return absf(j.global_position.y - -2080.0) < 4.0, 5.0)
	_check(absf(j.global_position.y - -2080.0) < 4.0, "he follows you up the stairs (y=%.0f)" % j.global_position.y)

	# Over the garden fence after you.
	p.teleport(Vector2(796, -1000))
	j.place(Vector2(772, -1000))
	p.set_facing(1)
	await _wait(0.3)
	_tap("jump")
	await _wait(0.4)
	await _shot("18_jamie_vaults")
	await _until(func(): return j.global_position.x > 812.0 and not j.frozen, 4.0)
	_check(j.global_position.x > 812.0 and absf(j.global_position.y - -1000.0) < 4.0,
			"he vaults the fence after you (%.0f, %.0f)" % [j.global_position.x, j.global_position.y])

	# A zombie looking right at him, you out of sight: nothing.
	if z:
		p.teleport(Vector2(400, 0))
		jb.script_take()
		j.place(Vector2(1500, 0))
		j.set_facing(1)
		_reset_zombie(z, Vector2(1530, 0))
		z.set_facing(-1)
		await _wait(1.5)
		_check(not z.is_hunting() and z.senses.awareness < 0.05, "a zombie looking right at him doesn't go for him (%s)" % z.brain.state_name())
		_reset_zombie(z, Vector2(2400, 0))
		# Left behind: he's put back on your heels out of sight, then catches up.
		jb.script_release()
		await _wait(5.0)
		_check(j.lane == p.lane and absf(j.global_position.x - p.global_position.x) < 90.0,
				"left behind, he catches up (%.0f px off)" % absf(j.global_position.x - p.global_position.x))

	# Saved with you: where he is, and his hand in yours.
	jb.set_hand(true)
	await _wait(0.6)
	_check(SaveManager.save("manual"), "save with jamie")
	jb.set_hand(false)
	j.place(Vector2(100, 0))
	SaveManager.load_slot("manual")
	await _wait(1.5)
	p = _player()
	main = get_tree().current_scene
	_check(main.companion != null and main.brain().is_holding() and p.hand_mode, "load brings him back, hand in hand")
	return p


# ------------------------------------------------------------- sequences

func _sequence(p: Player) -> void:
	var main := get_tree().current_scene
	var seq: SequencePlayer = main.sequences
	var jb: Companion = main.brain()
	var j: Human = main.companion
	CaptionManager.clear()
	p.teleport(Vector2(600, 0))
	p.set_facing(1)
	j.place(Vector2(585, 0))
	await _wait(0.5)
	var j_from := j.global_position.x
	seq.play("sandbox/demo")
	await _wait(0.3)
	_check(seq.is_playing() and not p.control, "a sequence takes control away")
	_check(jb.mode == Companion.Mode.SCRIPTED, "and takes jamie over")
	_check(not SaveManager.save("manual"), "nothing saves during a sequence")
	await _until(func(): return j.visual.anim == "show", 12.0)
	_check(j.global_position.x > j_from + 40.0 and j.visual.anim == "show",
			"it walks him over and he shows you his drawing (x %+.0f)" % (j.global_position.x - j_from))
	await _until(func(): return CaptionManager.is_busy(), 3.0)
	await _wait(0.6)
	await _shot("19_sequence_drawing")
	await _until(func(): return main.ui.is_black(), 15.0)
	_check(main.ui.is_black(), "a hard cut to black")
	await _until(func(): return main.ui.title_card.showing, 5.0)
	_check(main.ui.title_card.showing, "then a title card")
	await _wait(1.6)
	await _shot("20_sequence_title_card")
	await _until(func(): return not seq.is_playing(), 10.0)
	_check(not seq.is_playing() and p.control, "it ends and you get control back")
	_check(ChapterManager.has_flag("demo_seen") and jb.is_holding(), "its flag is set, and jamie's hand is back in yours")


func _the_line(p: Player) -> void:
	var main := get_tree().current_scene
	var seq: SequencePlayer = main.sequences
	main.despawn_companion()
	CaptionManager.clear()
	# The numbers: a gunshot carries 80% of its 900 px through walls; glass 40%.
	var shot := NoiseManager.make(Vector2(5000, 0), "gunshot")
	var glass := NoiseManager.make(Vector2(5000, 0), "glass")
	_check(NoiseManager.loudness_at(shot, Vector2(5600, -1000)) > 0.1 and NoiseManager.loudness_at(glass, Vector2(5600, -1000)) == 0.0,
			"a gunshot goes through walls (600 px into the gardens: %.2f), glass doesn't" % NoiseManager.loudness_at(shot, Vector2(5600, -1000)))
	_check(not Weapon.make("pistol").is_empty() and Weapon.make("pistol").rounds == 1 and Weapon.make("pistol").max_rounds == 6,
			"your pistol, for later: one bullet in a gun that holds six")
	# Ammo pips: one cartridge for one bullet; fire it and it just clicks.
	var pistol := Weapon.make("pistol")
	var pips := AmmoPips.new()
	p.add_child(pips)
	pips.position = Vector2(16, -30)
	pips.show_for(pistol)
	var one := pips.shown()
	var fired := pistol.fire(p)
	pips.show_for(pistol)
	var clicked := not pistol.fire(p)
	_check(one == 1 and fired and clicked and pips.shown() == 0 and _noise_kinds().has("dry_fire"),
			"aiming shows one cartridge for one bullet; fired, it's gone, and it clicks (%d)" % one)
	pips.queue_free()
	# The stage: you at 600 on the street. Pryce sits this one out; three test
	# zombies listen: one up the street, one in the gardens, one too far.
	p.teleport(Vector2(600, 0))
	p.set_facing(1)
	var pryce := _zombie()
	if pryce:
		pryce.process_mode = Node.PROCESS_MODE_DISABLED
	var zs := []
	for at in [Vector2(260, 0), Vector2(1100, -1000), Vector2(2300, 0)]:
		var z: Zombie = load("res://scenes/zombie/zombie.tscn").instantiate()
		main.area.add_child(z)
		z.place(at)
		z.home = at
		z.set_facing(1)
		zs.append(z)
	await _wait(0.4)
	seq.play("sandbox/the_line")
	await _until(func(): return ChapterManager.has_flag("line_truck_here"), 20.0)
	var truck: Vehicle = seq.actor("truck")
	_check(truck != null and absf(truck.global_position.x - 850.0) < 2.0 and truck.speed == 0.0,
			"the truck drives up and stops on its mark (x %.0f)" % (truck.global_position.x if truck else -1.0))
	_check(_noise_kinds().has("engine"), "its engine is a noise zombies hear")
	var marsh: Human = seq.actor("marsh")
	await _until(func(): return ChapterManager.has_flag("line_aiming"), 20.0)
	_check(marsh != null and marsh.visual.anim == "aim" and marsh.weapon != null and marsh.weapon.rounds == 8,
			"marsh walks over and draws his sidearm (%s)" % (marsh.visual.anim if marsh else "none"))
	var sa: Human = seq.actor("soldier_a")
	var sb: Human = seq.actor("soldier_b")
	_check(p.visual.anim == "reach_out" and not p.control and sa.visual.anim == "restrain" and sb.visual.anim == "push",
			"two soldiers hold you back (%s, %s, %s)" % [p.visual.anim, sa.visual.anim, sb.visual.anim])
	await _wait(0.6)
	await _shot("21_the_line")
	await _until(func(): return _noise_kinds().has("gunshot"), 5.0)
	await _shot("22_gunshot")
	_check(marsh.weapon.rounds == 7 and get_tree().current_scene.find_children("", "MuzzleFlash", true, false).size() > 0,
			"he fires: a round gone, a muzzle flash")
	await _wait(0.1)
	var near: Zombie = zs[0]
	var garden: Zombie = zs[1]
	var far: Zombie = zs[2]
	_check(near.brain.is_rushing() and garden.brain.is_rushing() and not far.brain.is_rushing(),
			"every zombie in range comes, through walls too; one too far doesn't (%s, %s, %s)" % [
				near.brain.state_name(), garden.brain.state_name(), far.brain.state_name()])
	await _wait(1.2)
	_check(absf(near.velocity.x) > Zombie.WALK + 10.0 and near.visual.anim == "lurch",
			"and it comes at a run, not a walk (%.0f px/s, %s)" % [absf(near.velocity.x), near.visual.anim])
	for z in zs:
		z.queue_free()
	await _until(func(): return ChapterManager.has_flag("line_driving_off"), 25.0)
	var x0 := truck.global_position.x
	await _wait(2.0)
	await _shot("23_truck_drives_off")
	_check(truck.global_position.x < x0 - 60.0 and absf(truck.speed) > 30.0 and seq.actor("marsh") == null,
			"marsh gets in, and the truck drives off (%.0f px)" % (truck.global_position.x - x0))
	await _until(func(): return not seq.is_playing(), 10.0)
	_check(not seq.is_playing() and p.control and p.visual.anim != "reach_out", "it ends: they let go and you have control")
	await seq.run_step({"do": "despawn", "all": true})
	await _wait(0.1)
	_check(seq.actor("truck") == null and seq.actor("flood") == null, "despawn takes them all away")
	if pryce:
		pryce.process_mode = Node.PROCESS_MODE_INHERIT


func _closeup() -> void:
	var main := get_tree().current_scene
	var seq: SequencePlayer = main.sequences
	await seq.run_step({"do": "closeup", "of": "marsh", "light": 180, "height": 90, "stay": true})
	var c := main.get_node_or_null("Closeup") as Closeup
	var d := c.drawing() if c else null
	_check(c != null and c.visible and c.showing == "marsh" and d.scale == Vector2.ONE
			and d.position == d.position.floor() and d.texture.get_size() == Vector2(200, 232),
			"a hard cut to marsh's face, at 1 texel = 1 px")
	await _wait(0.3)
	var left := await _face_sides()
	await _shot("24_closeup_left")
	c.set_light(270, 110)
	await _wait(0.3)
	await _shot("25_closeup_above")
	c.set_light(20, 70)
	await _wait(0.3)
	var right := await _face_sides()
	await _shot("26_closeup_right")
	if not headless:
		_check(left.x > left.y * 1.3 and right.y > right.x * 1.3,
				"the light walks across his face: lit from the left, the left side's brighter (%.2f / %.2f); from the right, the right (%.2f / %.2f)" % [left.x, left.y, right.x, right.y])
	await seq.run_step({"do": "closeup", "close": true})
	_check(not c.visible and c.showing == "", "and a hard cut back")
	# A sweep: the light finding his face as he turns to you, then cut back.
	await seq.run_step({"do": "closeup", "of": "marsh", "light": [200, 320], "time": 0.4, "hold": 0.1})
	_check(not c.visible and absf(c.angle - 320.0) < 1.0, "the light sweeps round (to %.0f) and it cuts back" % c.angle)


## Mean brightness of the left and right halves of the close-up's face.
func _face_sides() -> Vector2:
	if headless:
		return Vector2.ZERO
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var k := img.get_width() / 640.0
	var sides := Vector2.ZERO
	for side in 2:
		var total := 0.0
		var n := 0
		for y in range(int(160 * k), int(214 * k), 2):
			for x in range(int((262 + side * 58) * k), int((320 + side * 58) * k), 2):
				total += img.get_pixel(x, y).get_luminance()
				n += 1
		sides[side] = total / maxf(1.0, n)
	return sides


# ------------------------------------------------------------------ helpers

func _check(ok: bool, what: String) -> void:
	results.append(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1
	print(("PASS  " if ok else "FAIL  ") + what)


func _finish() -> void:
	print("\n".join(["", "---- %s: %d checks, %d failed ----" % [suite, results.size(), fails]]))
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
