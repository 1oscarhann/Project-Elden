class_name PlayerPhone
extends Node2D
## Your phone (chapter two on: the flag `phone`). The `phone` action rings mum:
## three rings in your ear, then her answerphone, the same words every time
## (phone:voicemail). At the beep you leave your next message (phone:msg1,
## msg2, ...). A message that's missing or empty means you just hang up.
##
## It's a risk:
##   - you stand still while it's up. Moving, changing stance or `phone` again
##     hangs up (interact too).
##   - the screen lights your face. This node is a light source LightSense
##     counts, so in the dark a zombie can see you.
##   - talking is noise (`voice`).
##
## The battery runs out:
##   - lifting it costs LIFT_COST, getting through to the answerphone CALL_COST,
##     and it drains IDLE_DRAIN per second in your pocket, never below FLOOR,
##     so the last of it always goes on a call.
##   - a call it can't pay for is the last one: her message cuts off mid-word
##     (phone:voicemail_cut) and the screen goes black for good (flag
##     `phone_dead`).
##   - after that, `phone` lifts a dead phone. You look at it and put it away.
## A sequence can make a call too (`phone` step), on the same battery, or
## offer you one (offer(): the game takes it out for you, once, mum on the
## screen; `phone` rings her, moving puts it away).

signal lifted
## reason: "hung_up" (you stopped it), "done" (the call ended), "dead" (the
## battery died on this call, or it was already dead).
signal put_away(reason: String)

const DIALOGUE := "phone"
const START := 19.0
const LIFT_COST := 1.0
const CALL_COST := 3.0
const IDLE_DRAIN := 1.0 / 90.0
const FLOOR := 3.5
const RINGS := 3
const RING_GAP := 2.9

## Where the phone is (and its light), facing right: at your ear, or in front
## of you while you look at it. Crouched, lower.
const AT_EAR := Vector2(1, -35)
const AT_LOOK := Vector2(6, -25)
const CROUCH_DROP := 10.0

enum Up { NONE, LOOK, RINGING, VOICEMAIL, MESSAGE, ENDED }

var battery := START
## The next message you'll leave (phone:msg<N>).
var next_message := 1
var dead := false
var up := Up.NONE

## LightSense reads these (group light_sources).
var light_radius := 46.0
var light_strength := 0.55

var _token := 0
var _scripted := false
## Out because the game offered it (offer()): `phone` dials instead of hanging up.
var _offered := false
## Offered while you were walking: a held direction doesn't put it away
## until you've let go of it once.
var _grace := false
var _ring: AudioStreamPlayer = null
var _glow: PointLight2D
var _layer: CanvasLayer
var screen: PhoneScreen

@onready var p: Player = get_parent()


func _ready() -> void:
	add_to_group("light_sources")
	_glow = PointLight2D.new()
	_glow.texture = LightTextures.radial(64)
	_glow.texture_scale = 1.1
	_glow.color = Color(0.74, 0.82, 0.94)
	_glow.energy = 0.0
	_glow.height = 18.0
	add_child(_glow)
	_layer = CanvasLayer.new()
	_layer.layer = 4
	add_child(_layer)
	screen = PhoneScreen.new()
	_layer.add_child(screen)
	CaptionManager.line_shown.connect(_on_line_shown)


## The phone works now (chapter two on).
func enabled() -> bool:
	return ChapterManager.has_flag("phone")


func is_up() -> bool:
	return up != Up.NONE


func is_lit() -> bool:
	return is_up() and not dead


## `phone` pressed: lift it, or hang up (or, offered, ring her).
func toggle() -> void:
	if _offered and up == Up.LOOK:
		_offered = false
		_token += 1
		_run(_token, false, true)
	elif is_up():
		hang_up()
	elif enabled() and can_lift():
		_start(false, false)


## The game asks, once: the phone comes out in your hand with mum on the
## screen, and waits. `phone` rings her; moving (or anything else) puts it
## away. Nothing's spent until you ring. A dead phone is just looked at.
func offer() -> void:
	if is_up():
		return
	if dead:
		_start(false, false)
		return
	_token += 1
	_scripted = false
	_offered = true
	_grace = true
	up = Up.LOOK
	_pose("phone_look")
	lifted.emit()
	screen.show_state("ready", battery)


func can_lift() -> bool:
	return p.state == Player.State.NORMAL and p.control and p.is_on_floor() \
			and not p.thrower.busy() and not p.melee.busy() and not p.hand_mode


## A scripted call (the `phone` step): control can be off, input doesn't hang
## up. last = true: this call kills it, whatever's left.
func call_mum(last := false) -> void:
	if is_up():
		hang_up()
	_start(true, last)


func hang_up() -> void:
	if not is_up():
		return
	_finish("hung_up")


# ------------------------------------------------------------------- frame

func _physics_process(delta: float) -> void:
	if enabled() and not dead and not is_up() and battery > FLOOR:
		battery = maxf(FLOOR, battery - IDLE_DRAIN * delta)
	if not is_up():
		return
	var crouched := p.motor.crouching
	var at := AT_LOOK if up == Up.LOOK else AT_EAR
	if crouched:
		at.y += CROUCH_DROP
	position = Vector2(at.x * p.facing, at.y)
	_glow.energy = move_toward(_glow.energy, 0.85 if is_lit() else 0.0, delta * 4.0)
	if _scripted:
		return
	if _grace:
		if absf(p.input_x()) > 0.5:
			return
		_grace = false
	# Anything that isn't standing still with it hangs up.
	var moved := absf(p.input_x()) > 0.5 or Input.is_action_pressed("crouch") != crouched
	if moved or p.state != Player.State.NORMAL or not p.control:
		hang_up()


func _process(delta: float) -> void:
	if not is_up() and _glow.energy > 0.0:
		_glow.energy = maxf(0.0, _glow.energy - delta * 4.0)


# -------------------------------------------------------------------- call

func _start(scripted: bool, last: bool) -> void:
	_token += 1
	_scripted = scripted
	_run(_token, last)


## offered: it's already out (offer()), so straight to dialling.
func _run(t: int, last: bool, offered := false) -> void:
	if not offered:
		up = Up.LOOK
		_pose("phone_look")
		lifted.emit()
	if dead:
		screen.show_state("dead", battery)
		AudioDirector.play_ui("click", -20)
		if not await _wait(2.2, t):
			return
		_finish("dead")
		return
	battery = maxf(0.5, battery - LIFT_COST)
	screen.show_state("calling", battery)
	AudioDirector.play_ui("key_back", -18)
	if not await _wait(0.8, t):
		return
	up = Up.RINGING
	_pose("phone")
	for i in RINGS:
		_ring = AudioDirector.play_ui("phone_ring", -12)
		if not await _wait(RING_GAP if i < RINGS - 1 else 2.4, t):
			return
	_ring = null
	AudioDirector.play_ui("click", -14)
	last = last or battery <= CALL_COST
	battery = 0.0 if last else battery - CALL_COST
	up = Up.VOICEMAIL
	screen.show_state("connected", battery)
	if not await _say("voicemail_cut" if last else "voicemail", t):
		return
	if last:
		_die()
		if not await _wait(1.8, t):
			return
		_finish("dead")
		return
	AudioDirector.play_ui("phone_beep", -12)
	if not await _wait(0.7, t):
		return
	var key := "msg%d" % next_message
	next_message += 1
	if _has_lines(key):
		up = Up.MESSAGE
		if not await _say(key, t):
			return
		if not await _wait(0.5, t):
			return
	up = Up.ENDED
	screen.show_state("ended", battery)
	AudioDirector.play_ui("click", -16)
	if not await _wait(0.6, t):
		return
	_finish("done")


## The battery's gone, on this call.
func _die() -> void:
	dead = true
	battery = 0.0
	ChapterManager.set_flag("phone_dead", true)
	screen.show_state("dead", 0.0)


func _finish(reason: String) -> void:
	_token += 1
	if _ring != null and is_instance_valid(_ring):
		_ring.stop()
		_ring.queue_free()
	_ring = null
	if up in [Up.VOICEMAIL, Up.MESSAGE]:
		CaptionManager.drop(DIALOGUE)
	up = Up.NONE
	_scripted = false
	_offered = false
	_grace = false
	if p.pose.begins_with("phone"):
		p.hold_pose("")
	screen.show_state("off", battery)
	put_away.emit(reason)


## Play one sequence of the phone's lines and wait for it. False if the call
## was hung up meanwhile.
func _say(key: String, t: int) -> bool:
	var done := [false]
	var cb := func(d: String, k: String) -> void:
		if d == DIALOGUE and k == key:
			done[0] = true
	CaptionManager.sequence_finished.connect(cb)
	if not CaptionManager.play(DIALOGUE, key):
		done[0] = true
	while not done[0] and t == _token and is_inside_tree():
		await get_tree().process_frame
	CaptionManager.sequence_finished.disconnect(cb)
	return t == _token


func _wait(seconds: float, t: int) -> bool:
	await get_tree().create_timer(seconds, false, true).timeout
	return t == _token and is_inside_tree()


func _has_lines(key: String) -> bool:
	var seqs: Dictionary = CaptionManager._dialogue(DIALOGUE).get("sequences", {})
	for line in seqs.get(key, []):
		if str((line as Dictionary).get("text", "")).strip_edges() != "":
			return true
	return false


func _pose(anim: String) -> void:
	p.hold_pose(anim + ("_crouch" if p.motor.crouching else ""))


## Talking into it is noise.
func _on_line_shown(sid: String, _name: String, _color: Color, _text: String, _dur: float) -> void:
	if up == Up.MESSAGE and sid == "you":
		NoiseManager.make(p.global_position, "voice", -1.0, p)


# ------------------------------------------------------------------ saving

func save_state() -> Dictionary:
	return {"battery": battery, "next": next_message, "dead": dead}


func load_state(d: Dictionary) -> void:
	if is_up():
		_finish("hung_up")
	battery = float(d.get("battery", START))
	next_message = int(d.get("next", 1))
	dead = bool(d.get("dead", false))
