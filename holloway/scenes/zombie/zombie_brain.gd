class_name ZombieBrain
extends Node
## What a zombie does. One state at a time:
##
##   IDLE           shamble about near home, stop, sway, groan
##   ALERTED        something (a noise, a glimpse): stop, turn to it, a beat
##   CHASE          it knows where the player is: lurch after them (follows through
##                  doors and up stairs; never ladders or fences)
##   ATTACK         close enough: lunge and grab. The player struggles or is bitten.
##   SEARCH         go to where it last saw / heard them and look about
##                  (a gunshot: no ALERTED beat, it goes there at a lurch)
##   LOSE_INTEREST  give up, stand a moment, drift home
##   STAGGER        hit or shoved: reels, then comes back angrier
##
## Hidden and quiet, the player's lost: sight gives nothing, and a search with nothing
## new to hear runs out. Unless it watched them hide.

## Every change of state (a Horde listens to its members).
signal state_changed(state: int)

enum S { IDLE, ALERTED, CHASE, ATTACK, SEARCH, LOSE_INTEREST, STAGGER, DEAD }
const NAMES := ["idle", "alerted", "chase", "attack", "search", "lose interest", "stagger", "dead"]

const ALERT_TIME := 0.9
const ATTACK_RANGE := 20.0
const LUNGE_FRAME := 2
const CHASE_MEMORY := 4.0        # seconds without sight before it starts searching
const SEARCH_LOOK := 1.2         # seconds per look left/right
const SEARCH_LOOKS := 3
const SEARCH_MAX := 14.0
const GIVE_UP_TIME := 2.0

var state := S.IDLE
var target := Vector2.ZERO
var _t := 0.0
var _goal_x := 0.0
var _wait := 0.0
var _looks := 0
var _unseen := 0.0
var _stagger_time := 0.6
var _grabbing: Player = null
var _lunged := false
var _groan_t := 5.0
## Running at a gunshot: a SEARCH that goes there at a lurch, not a walk.
var _rush := false
## In a horde, on its way back to its place (vs standing in it).
var _drifting := false

@onready var z: Zombie = owner
@onready var senses: ZombieSenses = $"../Senses"
@onready var nav: ZombieNav = $"../Nav"


func _ready() -> void:
	senses.heard.connect(_on_heard)
	_goal_x = z.global_position.x
	_groan_t = randf_range(3.0, 8.0)


func state_name() -> String:
	return "rush" if _rush else NAMES[state]


func tick(delta: float) -> void:
	_t += delta
	senses.tick(delta)
	_react_to_sight()
	match state:
		S.IDLE: _idle(delta)
		S.ALERTED: _alerted()
		S.CHASE: _chase(delta)
		S.ATTACK: _attack()
		S.SEARCH: _search(delta)
		S.LOSE_INTEREST: _lose_interest()
		S.STAGGER: _stagger(delta)
	_voice(delta)


func _enter(s: S) -> void:
	state = s
	_rush = false
	_t = 0.0
	_wait = 0.0
	_looks = 0
	_lunged = false
	match s:
		S.ALERTED:
			z.halt()
			z.sound("notice", -8.0)
		S.CHASE:
			_unseen = 0.0
			z.sound("growl", -4.0)
		S.LOSE_INTEREST:
			z.halt()
	state_changed.emit(s)


# ------------------------------------------------------------------ stimuli

func _react_to_sight() -> void:
	if state in [S.ATTACK, S.STAGGER, S.DEAD]:
		return
	if senses.knows_spot != null and state != S.CHASE:
		target = senses.last_seen
		_enter(S.CHASE)
		return
	if not senses.sees:
		return
	if senses.awareness >= 1.0:
		target = senses.last_seen
		if state != S.CHASE:
			_enter(S.CHASE)
	elif senses.awareness > 0.3 and state in [S.IDLE, S.LOSE_INTEREST]:
		_alert(senses.last_seen)


func _on_heard(pos: Vector2, loudness: float, kind: String) -> void:
	if state in [S.ATTACK, S.STAGGER, S.DEAD]:
		return
	if state == S.CHASE:
		if not senses.sees:
			target = pos            # lost sight, but it can hear them running
		return
	if kind == "gunshot":
		rush_to(pos)                # no stopping to listen: it comes running
		return
	if loudness > 0.02:
		_alert(pos)


## A gunshot: straight there at a lurch (chase speed), then a look round.
func rush_to(pos: Vector2) -> void:
	_enter(S.SEARCH)
	target = pos
	_rush = true
	z.sound("notice", -6.0)


func is_rushing() -> bool:
	return _rush


## Something drew its attention there (a sequence letting it go at you).
func alert(pos: Vector2) -> void:
	_alert(pos)


func _alert(pos: Vector2) -> void:
	target = pos
	if state in [S.IDLE, S.LOSE_INTEREST]:
		_enter(S.ALERTED)
	elif state == S.SEARCH:
		_enter(S.SEARCH)            # something new: go there instead


## Hit by the player / a brick / a bottle, or shoved off them.
func stagger(dir: int, kind: String) -> void:
	_release()
	_stagger_time = 1.3 if kind == "shove" else 0.6
	z.velocity = Vector2(dir * (90.0 if kind == "shove" else 50.0), 0.0)
	z.set_facing(-dir)
	z.visual.play("stagger", 1.0, true)
	var p := senses.player()
	if p != null:
		target = p.global_position
		senses.awareness = 1.0
	_enter(S.STAGGER)


func die() -> void:
	_release()
	state = S.DEAD
	nav.cancel()
	state_changed.emit(state)


# ------------------------------------------------------------------ states

func _idle(delta: float) -> void:
	if not is_nan(z.drift_x):
		_drift(delta)
		return
	if _wait > 0.0:
		_wait -= delta
		z.halt()
		z.visual.play("idle")
		return
	if nav.go_to(Vector2(_goal_x, z.global_position.y), Zombie.SHAMBLE):
		_wait = randf_range(1.5, 4.0)
		_goal_x = z.home.x + randf_range(-z.patrol, z.patrol)
	z.visual.play("shamble")


## In a calm horde: keep to its place in the pack as the Horde moves it
## along, at its own pace, with the odd stop to sway. Out of step.
func _drift(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		z.halt()
		z.visual.play("idle")
		return
	var dx := z.drift_x - z.global_position.x
	if absf(dx) < (4.0 if _drifting else 14.0):
		_drifting = false
		z.halt()
		z.visual.play("idle")
		return
	if randf() < delta * 0.12:
		_wait = randf_range(0.5, 1.4)
		return
	_drifting = true
	nav.go_to(Vector2(z.drift_x, z.global_position.y), Zombie.SHAMBLE * z.pace * (1.4 if absf(dx) > 40.0 else 1.0))
	z.visual.play("shamble", z.pace)


func _alerted() -> void:
	z.halt()
	z.face_toward(target)
	z.visual.play("idle")
	if _t >= ALERT_TIME:
		_enter(S.CHASE if senses.awareness >= 1.0 else S.SEARCH)


func _chase(delta: float) -> void:
	var p := senses.player()
	if senses.sees:
		_unseen = 0.0
		target = senses.last_seen
	else:
		_unseen += delta
	# Watched them hide: go and drag them out.
	if senses.knows_spot != null:
		target = (senses.knows_spot as Node2D).global_position
		if z.global_position.distance_to(target) < ATTACK_RANGE + 6.0 and p != null and p.is_hidden():
			p.hide.force_out()
			senses.knows_spot = null
			_enter(S.ATTACK)
			return
	elif senses.sees and p != null and _in_reach(p):
		_enter(S.ATTACK)
		return
	var arrived := nav.go_to(target, Zombie.LURCH)
	z.visual.play("lurch")
	if (arrived and not senses.sees) or _unseen > CHASE_MEMORY:
		_enter(S.SEARCH)


func _attack() -> void:
	var p := senses.player()
	if _grabbing != null:
		# Holding them: they struggle (PlayerHealth) or they're bitten.
		if not is_instance_valid(_grabbing) or _grabbing.state != Player.State.GRABBED:
			_release()
			_enter(S.CHASE)
		return
	z.halt()
	if p != null:
		z.face_toward(p.global_position)
	z.visual.play("attack")
	if not _lunged and z.visual.frame_index() >= LUNGE_FRAME:
		_lunged = true
		z.sound("growl", -2.0)
		if p != null and _in_reach(p, 6.0) and p.grab(z):
			_grabbing = p
			return
	if z.visual.is_done():
		_enter(S.CHASE)


func _search(delta: float) -> void:
	if _t > SEARCH_MAX and not _rush:
		_enter(S.LOSE_INTEREST)
		return
	if _looks == 0 and _rush:
		if not nav.go_to(target, Zombie.LURCH):
			z.visual.play("lurch")
			return
		_rush = false
	if _looks == 0 and not nav.go_to(target, Zombie.WALK):
		z.visual.play("shamble", 1.6)
		return
	# There: look one way, then the other.
	z.halt()
	z.visual.play("idle")
	_wait -= delta
	if _wait <= 0.0:
		_wait = SEARCH_LOOK
		_looks += 1
		z.set_facing(-z.facing)
		if _looks > SEARCH_LOOKS:
			_enter(S.LOSE_INTEREST)


func _lose_interest() -> void:
	z.halt()
	z.visual.play("idle")
	if _t >= GIVE_UP_TIME:
		z.sound("groan", -12.0)
		z.home = z.global_position if absf(z.global_position.x - z.home.x) > 600.0 else z.home
		_goal_x = z.home.x
		senses.awareness = 0.0
		_enter(S.IDLE)


func _stagger(_delta: float) -> void:
	z.velocity.x = move_toward(z.velocity.x, 0.0, 200.0 * get_physics_process_delta_time())
	if _t >= _stagger_time:
		_enter(S.CHASE)


# ------------------------------------------------------------------ helpers

func _in_reach(p: Player, extra := 0.0) -> bool:
	var d := p.global_position - z.global_position
	return absf(d.x) < ATTACK_RANGE + extra and absf(d.y) < 24.0 and not p.is_hidden()


func _release() -> void:
	_grabbing = null


func _voice(delta: float) -> void:
	_groan_t -= delta
	if _groan_t > 0.0:
		return
	match state:
		S.CHASE:
			_groan_t = randf_range(1.8, 3.2)
			z.sound("growl", -8.0)
		S.IDLE, S.SEARCH, S.LOSE_INTEREST:
			_groan_t = randf_range(5.0, 10.0)
			z.sound("groan", -12.0)
		_:
			_groan_t = 2.0
