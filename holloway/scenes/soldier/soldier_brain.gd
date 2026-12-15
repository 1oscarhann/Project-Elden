class_name SoldierBrain
extends Node
## What a soldier does. One state at a time:
##
##   PATROL      walks his route (Soldier.route), stops at each end, looks about
##   POST        stands his post, looks behind him now and then
##   SUSPICIOUS  a glimpse (half aware) or a noise: he stops, puts the torch on
##               it ("who's there?"), then goes to look
##   SEARCH      at the last place he saw or heard something: sweeps the torch,
##               looks both ways. Runs out if nothing new turns up.
##   ALERT       he's seen you: a shout (noise), the alarm, he aims, and after
##               AIM_TIME he fires if he can still see you. One shot. Break his
##               line of sight in that beat, or get into a hiding spot he didn't
##               watch you get into. If he did watch: he walks over, pulls you
##               out, and that's it.
##   RETURN      back to his route or his post
##   ENGAGE      one of the dead in sight: he aims and shoots it. Every shot is
##               a gunshot (900 px), so more of them come.
##
## Hidden and quiet, you're lost to him, like with a zombie.

signal state_changed(state: int)

enum S { PATROL, POST, SUSPICIOUS, SEARCH, ALERT, RETURN, ENGAGE }
const NAMES := ["patrol", "post", "suspicious", "search", "alert", "return", "engage"]

const PATROL_SPEED := 34.0
const WALK := 46.0               # going to look
const RUN := 92.0                # the alarm, a gunshot, a mate's shout
const PAUSE_MIN := 2.0           # at each end of his route
const PAUSE_MAX := 4.0
const SUSPECT_TIME := 1.1        # stopped, torch on it, before he goes to look
const AIM_TIME := 0.9            # the beat between the shout and the shot
const FLUSHED_AIM := 0.35        # pulled out of your spot: no beat to speak of
const ENGAGE_AIM := 0.55
const RELOAD_TIME := 2.2
const SEARCH_LOOK := 1.4         # seconds per look left / right
const SEARCH_LOOKS := 3
const SEARCH_MAX := 16.0
const FLUSH_RANGE := 30.0        # this close to the spot he watched you get into
const ARRIVE := 5.0
const STUCK_TIME := 0.7          # walking into a wall: call it arrived
## How loud a noise has to be (0..1 where he stands) to turn him.
const HEAR := 0.05
## A noise this loud he goes to straight away, at a run.
const HEAR_RUN := 0.6

var state := S.POST
var target := Vector2.ZERO
var _t := 0.0
var _wait := 0.0
var _looks := 0
var _leg := 0
var _step := 1
var _looked := false
var _wait_half := 0.0
var _rush := false
var _aim_t := 0.0
var _reload := 0.0
var _post_t := 0.0
var _stuck := 0.0
var _sweep := 0.0
var _shot_you := false
var _zombie: Zombie = null

@onready var s: Soldier = owner
@onready var senses: SoldierSenses = $"../Senses"


func _ready() -> void:
	senses.heard.connect(_on_heard)
	state = S.PATROL if s.route.size() > 0 else S.POST
	_post_t = s.post_turn * randf_range(0.6, 1.2)


func state_name() -> String:
	return ("rush" if _rush and state == S.SEARCH else NAMES[state])


## Something's up: he's not on his round.
func is_on_edge() -> bool:
	return state in [S.SUSPICIOUS, S.SEARCH, S.ALERT, S.ENGAGE]


func tick(delta: float) -> void:
	_t += delta
	_reload = maxf(0.0, _reload - delta)
	senses.tick(delta)
	_react()
	match state:
		S.PATROL: _patrol(delta)
		S.POST: _post(delta)
		S.SUSPICIOUS: _suspicious()
		S.SEARCH: _search(delta)
		S.ALERT: _alert(delta)
		S.RETURN: _return(delta)
		S.ENGAGE: _engage(delta)
	if state != S.SEARCH:
		s.torch_tilt = move_toward(s.torch_tilt, 0.0, delta * 0.6)


func _enter(st: S) -> void:
	var was := state
	state = st
	_t = 0.0
	_wait = 0.0
	_looks = 0
	_stuck = 0.0
	if st != S.SEARCH:
		_rush = false
	if st not in [S.ALERT, S.ENGAGE]:
		s.hold_anim("")
	match st:
		S.SUSPICIOUS:
			s.halt()
			SoldierBarks.say(s, "suspicious")
		S.ALERT:
			s.halt()
			_aim_t = AIM_TIME
			_shot_you = false
			SoldierBarks.say(s, "alert", true)
			NoiseManager.make(s.global_position + Vector2(0, -30), "shout", -1.0, s)
			get_tree().call_group("alarm", "raise", senses.last_seen, s)
		S.ENGAGE:
			s.halt()
			_aim_t = ENGAGE_AIM
			if was != S.ENGAGE:
				SoldierBarks.say(s, "engage")
		S.RETURN:
			if was == S.SEARCH:
				SoldierBarks.say(s, "lost")
		S.POST:
			s.set_facing(s.start_facing)
	s._update_stance()
	state_changed.emit(st)


# ------------------------------------------------------------------ stimuli

func _react() -> void:
	if state == S.ALERT:
		return
	# Watched you hide, or he's seen enough: that's it.
	if senses.knows_spot != null or (senses.sees and senses.awareness >= 1.0):
		_enter(S.ALERT)
		return
	if state == S.ENGAGE:
		return
	if senses.zombie != null:
		_zombie = senses.zombie
		_enter(S.ENGAGE)
		return
	if senses.sees and senses.awareness >= SoldierSenses.SUSPICIOUS:
		_suspect(senses.last_seen)


func _on_heard(pos: Vector2, loud: float, kind: String) -> void:
	if s.scripted or state in [S.ALERT, S.ENGAGE]:
		return
	if kind in ["gunshot", "shout"] or loud >= HEAR_RUN:
		search(pos, true)
	elif loud >= HEAR:
		_suspect(pos)


## A glimpse or a noise at pos.
func _suspect(pos: Vector2) -> void:
	target = pos
	match state:
		S.PATROL, S.POST, S.RETURN:
			_enter(S.SUSPICIOUS)
		S.SEARCH:
			if not _rush:
				_looks = 0          # something new: go there instead
				_t = minf(_t, SEARCH_MAX * 0.5)


## Go and look at pos (run: the alarm, a gunshot, a shout).
func search(pos: Vector2, run := false) -> void:
	target = pos
	_enter(S.SEARCH)
	_rush = run


## CampAlarm: everyone looks where it went up.
func alarm(pos: Vector2) -> void:
	if state in [S.ALERT, S.ENGAGE]:
		return
	search(pos, true)
	SoldierBarks.say(s, "alarm")


func alarm_over() -> void:
	if state in [S.SEARCH, S.SUSPICIOUS]:
		_enter(S.RETURN)


# ------------------------------------------------------------------- states

func _patrol(delta: float) -> void:
	if s.route.is_empty():
		_enter(S.POST)
		return
	if _wait > 0.0:
		_wait -= delta
		s.halt()
		# Half way through the stop: a look back the way he came.
		if not _looked and _wait < _wait_half:
			_looked = true
			s.set_facing(-s.facing)
		return
	_leg = clampi(_leg, 0, s.route.size() - 1)
	if _go(s.route[_leg], PATROL_SPEED, delta):
		_wait = randf_range(PAUSE_MIN, PAUSE_MAX)
		_wait_half = _wait * 0.5
		_looked = false
		if s.route.size() > 1:
			if _leg + _step < 0 or _leg + _step >= s.route.size():
				_step = -_step
			_leg += _step


func _post(delta: float) -> void:
	if absf(s.global_position.x - s.home.x) > ARRIVE * 2.0:
		_enter(S.RETURN)
		return
	s.halt()
	if s.post_turn <= 0.0:
		return
	_post_t -= delta
	if _post_t <= 0.0:
		if s.facing == s.start_facing:
			s.set_facing(-s.start_facing)
			_post_t = randf_range(1.8, 3.0)
		else:
			s.set_facing(s.start_facing)
			_post_t = s.post_turn * randf_range(0.8, 1.3)


func _suspicious() -> void:
	s.halt()
	s.face_toward(target)
	if _t >= SUSPECT_TIME:
		search(target, false)


func _search(delta: float) -> void:
	if _t > SEARCH_MAX:
		_enter(S.RETURN)
		return
	if _looks == 0 and not _go(target.x, RUN if _rush else WALK, delta):
		return
	# There: sweep the torch, look one way, then the other.
	s.halt()
	_sweep += delta
	s.torch_tilt = sin(_sweep * 2.6) * 0.16
	_wait -= delta
	if _wait <= 0.0:
		_wait = SEARCH_LOOK
		_looks += 1
		if _looks == 1:
			SoldierBarks.say(s, "search")
		else:
			s.set_facing(-s.facing)
		if _looks > SEARCH_LOOKS:
			_enter(S.RETURN)


func _alert(delta: float) -> void:
	var p := senses.player()
	if p == null or p.is_dead():
		s.hold_anim("")
		s.halt()
		return
	# He watched you get in there: over he comes, and out you come.
	if senses.knows_spot != null:
		var spot := senses.knows_spot as Node2D
		s.hold_anim("")
		if not _go(spot.global_position.x, RUN * 0.75, delta, FLUSH_RANGE):
			return
		s.face_toward(spot.global_position)
		senses.knows_spot = null
		p.hide.force_out()
		SoldierBarks.say(s, "found", true)
		_aim_t = FLUSHED_AIM
		senses.awareness = 1.0
	s.halt()
	if senses.sees:
		target = p.global_position
		s.face_toward(target)
		get_tree().call_group("alarm", "report", target)
	if _shot_you:
		return
	_aim_pose()
	_aim_t -= delta
	if _aim_t > 0.0:
		return
	if senses.sees:
		_fire_at_player(p)
	else:
		# Lost you in the beat: after you, at a run.
		search(target, true)


func _fire_at_player(p: Player) -> void:
	if not _fire():
		return
	_shot_you = true
	p.kill("shot")


func _return(delta: float) -> void:
	var x := s.home.x
	if not s.route.is_empty():
		x = _nearest_point()
	if _go(x, PATROL_SPEED, delta):
		_enter(S.PATROL if not s.route.is_empty() else S.POST)


func _engage(delta: float) -> void:
	if _zombie == null or not is_instance_valid(_zombie) or _zombie.dead:
		_zombie = senses.nearest_zombie()
		if _zombie == null:
			# A moment on the spot, rifle up, then back to it.
			s.halt()
			if _t > 0.8:
				_enter(S.RETURN)
			return
		_aim_t = ENGAGE_AIM
	_t = 0.0
	s.halt()
	s.face_toward(_zombie.global_position)
	_aim_pose()
	_aim_t -= delta
	if _aim_t > 0.0:
		return
	if _fire():
		_zombie.take_hit(100, s.facing, "shot")
		_aim_t = ENGAGE_AIM + 0.25


# ------------------------------------------------------------------ helpers

## Shouldered; a shot's kick plays out first.
func _aim_pose() -> void:
	if s.pose == "fire" and not s.visual.is_done():
		return
	s.hold_anim("aim")


## One shot: the kick, the flash, the gunshot (the dead come to it). Empty:
## a reload, and nothing this time.
func _fire() -> bool:
	if s.weapon == null or _reload > 0.0:
		return false
	if s.weapon.is_empty():
		_reload = RELOAD_TIME
		s.weapon.rounds = s.weapon.max_rounds
		AudioDirector.play_at("clunk", s.global_position + Vector2(0, -24), -10.0)
		return false
	s.hold_anim("fire")
	s.visual.play("fire", 1.0, true)
	s.weapon.fire(s)
	return true


## Walk (or run) to x. True once he's there (or he's walked into a wall).
func _go(x: float, speed: float, delta: float, near := ARRIVE) -> bool:
	if absf(x - s.global_position.x) <= near:
		s.halt()
		_stuck = 0.0
		return true
	s.move_to(x, speed)
	if absf(s.velocity.x) < 1.0:
		_stuck += delta
		if _stuck > STUCK_TIME:
			s.halt()
			_stuck = 0.0
			return true
	else:
		_stuck = 0.0
	return false


## The point of his route nearest where he is now (he picks it up from there).
func _nearest_point() -> float:
	var best := 0
	for i in s.route.size():
		if absf(s.route[i] - s.global_position.x) < absf(s.route[best] - s.global_position.x):
			best = i
	_leg = best
	return s.route[best]


# ------------------------------------------------------------------- saving

func save_state() -> Dictionary:
	# Mid-shot or mid-aim isn't a place to come back to: a search there.
	var st := state
	if st in [S.ALERT, S.ENGAGE, S.SUSPICIOUS]:
		st = S.SEARCH
	return {"state": NAMES[st], "target": SaveManager.v2a(target), "leg": _leg, "step": _step,
			"aware": senses.awareness}


func load_state(d: Dictionary) -> void:
	if d.is_empty():
		return
	target = SaveManager.a2v(d.get("target"), target)
	_leg = int(d.get("leg", _leg))
	_step = int(d.get("step", _step))
	senses.awareness = float(d.get("aware", 0.0))
	senses.knows_spot = null
	var st := NAMES.find(str(d.get("state", "")))
	if st < 0:
		st = S.PATROL if not s.route.is_empty() else S.POST
	_enter(st as S)
