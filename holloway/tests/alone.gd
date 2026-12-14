extends "res://tests/walk.gd"
## Phase 3.5: chapter two with its script, at 4x, from the chapter card to
## the "chapter three / the line" card and back to the title screen. Real
## inputs where you play: his hand (held, then let go), his drawing, the
## phone the game offers you once (you ring), the petrol station and the
## sleep, the radio car's broadcast (and walking away from it). The level's
## traversal is tests/out_of_town.tscn's job, so the countryside is skipped
## (the dead are kept still). Then the hill: the camp, the last call, the
## card. Screenshots of every beat (110-123) when it runs with a window.
##     godot --path . res://tests/alone.tscn
##     godot --headless --path . res://tests/alone.tscn

const SPEED := 4.0

## Every caption shown: [speaker id, speaker name, text].
var said: Array = []
var main: Node
var p: Player


func _init() -> void:
	suite = "alone"


func _run() -> void:
	await _frames(2)
	SaveManager.delete_all()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
	SequencePlayer.disabled = false
	Engine.time_scale = SPEED
	Engine.physics_ticks_per_second = int(60 * SPEED)
	Engine.max_physics_steps_per_frame = 32
	CaptionManager.line_shown.connect(func(sid: String, sname: String, _c: Color, text: String, _d: float):
		said.append([sid, sname, text]))
	get_tree().physics_frame.connect(_calm)
	SaveManager.new_game("ch02")
	await _wait(2.0)
	main = get_tree().current_scene
	var card: TitleCard = main.ui.title_card if main != null else null
	_check(card != null and card.showing and card._title.text == "alone" and card._heading.text == "chapter two",
			"chapter two's card: alone (%s / %s)" % [card._heading.text if card else "", card._title.text if card else ""])
	await _shot("110_chapter_two_card")
	await _until(func(): return _seq() != null and _seq().playing == "ch02/dawn", 15.0)
	p = _player()
	area = main.area if main != null else null
	if p == null or area == null:
		_check(false, "chapter two starts with you out of town")
		return _end()
	_check(_seq().playing == "ch02/dawn" and not p.control, "it opens with its scene, control off")
	_check(main.companion == null and TimeOfDay.current == "dawn", "alone, at dawn")

	await _dawn()
	await _the_phone()
	await _the_petrol_station()
	await _the_radio()
	await _the_hill()
	_end()


# ------------------------------------------------------------------ (a) dawn

func _dawn() -> void:
	await _wait(0.6)
	_check(p.pose == "kneel" and p.facing == -1 and absf(p.global_position.x - 916.0) < 3.0,
			"still kneeling by him, where chapter one left you (%s, %s)" % [p.pose, p.global_position])
	await _shot("111_dawn")
	await _until(func(): return ChapterManager.has_flag("done_ch02/dawn") and p.control, 20.0)
	_check(p.control and p.pose == "", "then you get up, and it's yours")

	# His hand, one last time.
	var hand := area.find_child("LastHand", true, false) as LastHand
	_check(hand != null, "his hand is there to hold")
	if hand == null:
		return
	await _walk_to(902.0)
	_check(_is_target(p, "LastHand"), "his hand gets the button")
	p.reach.use()
	await _until(func(): return hand.is_holding(), 6.0)
	_check(hand.is_holding() and p.pose == "kneel_hold" and p.facing == -1
			and absf(p.global_position.x - (hand.global_position.x + hand.kneel_dx)) < 3.0,
			"you kneel at his side and hold it (%s at %.0f)" % [p.pose, p.global_position.x])
	_check(ChapterManager.has_flag("held_his_hand"), "it's remembered (held_his_hand)")
	var quiet := said.size()
	await _wait(3.0)
	_check(hand.is_holding() and p.pose == "kneel_hold", "for as long as you like")
	_check(said.size() == quiet, "no caption, no words")
	await _shot("112_his_hand")
	_tap("interact")
	await _wait(0.4)
	_check(not hand.is_holding() and p.pose == "" and p.control, "you let go when you choose")

	# His drawing, on the road by his head.
	var drawing := area.find_child("Drawing", true, false) as UseSpot
	_check(drawing != null and (drawing.get_node("Art") as CanvasItem).visible, "his drawing on the road")
	if drawing == null:
		return
	await _walk_to(drawing.global_position.x + 4.0)
	_check(_is_target(p, "UseSpot"), "the drawing gets the button")
	p.reach.use()
	await _until(func(): return _closeup_open(), 6.0)
	_check(_closeup_name() == "drawing", "the close-up again (%s)" % _closeup_name())
	var c := main.get_node("Closeup") as Closeup
	_check(c._light.color.is_equal_approx(Color(0.62, 0.68, 0.82)) and c.height >= 600.0,
			"in flat grey dawn light, not the floodlight (%s, height %.0f)" % [c._light.color, c.height])
	await _wait(1.0)
	await _shot("113_the_drawing")
	await _until(func(): return ChapterManager.has_flag("done_ch02/drawing") and p.control, 15.0)
	_check(ChapterManager.has_flag("has_drawing") and not _closeup_open(), "it stays with you (has_drawing)")
	_check(not (drawing.get_node("Art") as CanvasItem).visible and not drawing.can_interact(p),
			"and it's gone from the road")


# ------------------------------------------------------------- (b) the phone

func _the_phone() -> void:
	var battery := p.phone.battery
	await _walk_to(1166.0)
	await _until(func(): return p.phone.is_up(), 6.0)
	_check(_seq() != null and _seq().playing == "ch02/first_call", "leaving him, the game asks once")
	_check(p.phone.up == PlayerPhone.Up.LOOK and p.pose == "phone_look" and p.control,
			"the phone in your hand, waiting (%s, %s)" % [p.phone.up, p.pose])
	await _wait(1.0)
	_check(p.phone.is_up(), "standing still, it waits for you")
	_check(p.phone.battery >= battery - 0.1, "nothing spent until you ring (%.1f)" % p.phone.battery)
	await _shot("114_the_phone")
	_tap("phone")
	await _until(func(): return p.phone.up == PlayerPhone.Up.RINGING, 3.0)
	_check(p.phone.up == PlayerPhone.Up.RINGING and p.pose == "phone", "you ring her: it rings in your ear")
	await _wait(0.8)
	await _shot("115_ringing")
	await _until_said("leave a message", 30.0)
	await _until_said("something's happened", 20.0)
	await _until(func(): return not p.phone.is_up(), 30.0)
	_check(ChapterManager.has_flag("rang_mum") and ChapterManager.has_flag("done_ch02/first_call"),
			"her answerphone, your first message, and it's put away")
	_check(p.phone.battery < battery - 2.0 and not p.phone.dead, "it cost you (%.1f -> %.1f)" % [battery, p.phone.battery])


# ---------------------------------------------------- (c) the petrol station

func _the_petrol_station() -> void:
	await _walk_to(2743.0)
	await _door(p, Lanes.INTERIOR)
	_check(p.lane == Lanes.INTERIOR, "into the petrol station")
	var sleep := area.find_child("Sleep", true, false) as UseSpot
	var window := _dawn_window()
	_check(window != null and window.color.is_equal_approx(HouseSection.LIGHTS.dawn[1]),
			"grey dawn through the shop's windows")
	if sleep == null:
		_check(false, "somewhere in the office to sleep")
		return
	await _walk_to(sleep.global_position.x)
	_check(_is_target(p, "UseSpot"), "the office floor gets the button")
	p.reach.use()
	await _until(func(): return p.pose == "huddle", 4.0)
	_check(_seq() != null and _seq().playing == "ch02/sleep" and p.pose == "huddle", "you sit down against the wall")
	await _wait(0.8)
	await _shot("116_sleep")
	await _until(func(): return ChapterManager.has_flag("dusk"), 15.0)
	await _until(func(): return ChapterManager.has_flag("done_ch02/sleep") and p.control, 20.0)
	await _frames(3)
	_check(TimeOfDay.current == "night" and window != null and window.color.is_equal_approx(HouseSection.LIGHTS.moon[1]),
			"the day goes by: it's night, and the windows are moonlight")
	_check(SaveManager.last_checkpoint() == "dusk", "a checkpoint when you wake (%s)" % SaveManager.last_checkpoint())
	_check(not sleep.can_interact(p), "and you won't sleep again")
	await _shot("117_dusk")
	await _walk_to(2897.0)
	await _door(p, Lanes.GARDEN)
	_check(p.lane == Lanes.GARDEN, "the back door opens now: out into the field")


func _dawn_window() -> Lamp:
	for n in area.find_children("Light_dawn", "Lamp", true, false):
		return n as Lamp
	return null


# ------------------------------------------------------------- (d) the radio

func _the_radio() -> void:
	await _walk_to(3365.0)
	await _door(p, Lanes.STREET)
	_check(p.lane == Lanes.STREET, "up onto the bypass")
	var radio := area.find_child("Radio", true, false) as RadioBroadcast
	_check(radio != null and not radio.is_talking(), "the radio car, too far off to make out")
	if radio == null:
		return
	await _walk_to(radio.global_position.x - 90.0, true)
	await _until(func(): return radio.is_talking(), 6.0)
	_check(radio.is_talking(), "close to it, you can make out the words")
	await _until_said("help is coming", 20.0)
	var who := CaptionManager.speaker_name("commander")
	_check(who == Names.of("villain") and _spoke("commander", "this is the line."),
			"the broadcast: %s again, the line by name" % who)
	await _shot("118_the_radio")
	await _until_said("you will be looked after", 20.0)
	await _until(func(): return not radio.is_talking(), 10.0)
	await _until(func(): return radio.is_talking(), 12.0)
	_check(radio.is_talking(), "and again, on a loop")
	await _walk_to(radio.global_position.x - 260.0, true)
	await _wait(0.3)
	var cap: CaptionDisplay = main.get_node("UI/Captions")
	_check(not radio.is_talking() and not CaptionManager.is_busy(),
			"walk away and the words stop mid-line ('%s')" % cap.current_text())


# --------------------------------------------------------------- (f) the hill

func _the_hill() -> void:
	# The countryside is out_of_town's: skip ahead to below the hill.
	var at := Vector2(8300, 0)
	area.streamer.prime(at.x)
	p.teleport(at)
	await _frames(3)
	var battery := p.phone.battery
	await _walk_to(8840.0)
	await _until(func(): return _seq() != null and _seq().playing == "ch02/hill", 4.0)
	_check(_seq() != null and _seq().playing == "ch02/hill" and not p.control, "the top of the hill")
	await _until(func(): return not p.is_walking_to() and absf(p.global_position.x - 8930.0) < 3.0, 15.0)
	await _wait(2.0)
	_check(_layer("Valley") > 0.9, "the valley, the line's camp lit in it (%.2f)" % _layer("Valley"))
	await _shot("119_the_camp")
	await _until(func(): return p.phone.is_up(), 10.0)
	_check(p.phone.is_up() and battery > 0.0, "your phone has charge: you ring her one last time")
	var mark := said.size()
	var cut := "hi, it's me. i'm prob"
	var heard := func(): return said.slice(mark).any(func(l): return l[0] == "mum" and l[2] == cut)
	await _until(heard, 40.0)
	await _wait(0.2)
	await _shot("120_last_call")
	await _until(func(): return ChapterManager.has_flag("phone_dead"), 10.0)
	_check(heard.call() and p.phone.dead and p.phone.battery == 0.0,
			"it dies partway through her message (dead %s, %.1f%%)" % [p.phone.dead, p.phone.battery])
	await _until(func(): return main.ui.title_card.showing and main.ui.title_card._title.text != "", 30.0)
	await _wait(1.5)
	var card: TitleCard = main.ui.title_card
	_check(card._heading.text == "chapter three" and card._title.text == "the line",
			"the card: %s / %s" % [card._heading.text, card._title.text])
	await _shot("121_chapter_three")
	await _until(func(): return get_tree().current_scene != null \
			and get_tree().current_scene.scene_file_path == SaveManager.TITLE_SCENE, 30.0)
	_check(get_tree().current_scene != null and get_tree().current_scene.scene_file_path == SaveManager.TITLE_SCENE,
			"then the title screen (chapter three isn't built yet)")


# ------------------------------------------------------------------ helpers

## Keep the dead still: this is about the script, not the stealth.
func _calm() -> void:
	for z in get_tree().get_nodes_in_group("zombies"):
		z.scripted = true


func _end() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	_finish()


func _door(pl: Player, lane: int) -> void:
	pl.reach.use()
	await _until(func(): return pl.lane == lane, 3.0)
	await _wait(0.4)


func _layer(layer_name: String) -> float:
	var l := area.get_node_or_null("Street" + layer_name) as CanvasItem
	return l.modulate.a if l != null and l.visible else 0.0


func _seq() -> SequencePlayer:
	return get_tree().get_first_node_in_group("sequences") as SequencePlayer


func _spoke(sid: String, text: String) -> bool:
	for l in said:
		if l[0] == sid and (l[2] as String).contains(text):
			return true
	return false


func _until_said(text: String, timeout: float) -> void:
	if not headless:
		timeout *= 3.0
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
