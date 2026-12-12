class_name Companion
extends Node
## Jamie's brain. It drives the Human it belongs to.
##
##   FOLLOW    on your heels, about FOLLOW_GAP px behind. Sneaks when you
##             sneak (and never runs while you do), walks when you walk, runs
##             to catch up when he's far behind (and running is loud).
##   HOLD      hand in hand ([interact] on him toggles it): pinned HOLD_GAP
##             px behind you so the two hands meet, and you can't sprint
##             (Player.hand_mode). Over a fence or through a door the hands
##             come apart; they join again on the other side.
##   HIDE      you hid: he squeezes in with you if the spot has room
##             (HidingSpot.capacity 2), else takes the nearest free spot
##             within HIDE_RANGE, else crouches beside you. Out when you are.
##   SCRIPTED  a sequence has him. Nothing here moves him.
##
## How he follows: you leave a trail. Every door, fence, ladder or drop you
## take is a step (Player.traversed). He walks to where you took it and
## takes it the same way, so he goes where you went and never needs to path.
## If he falls too far behind or gets stuck, he's put back on your heels from
## somewhere out of sight (a place you walked through), never on screen.
##
## Zombies never target him: their senses only see the "player" group. His
## footsteps still make noise.

signal hand_changed(held: bool)

enum Mode { FOLLOW, HOLD, HIDE, SCRIPTED }

const FOLLOW_GAP := 26.0
const SLACK := 8.0
## Further behind than this and he runs (unless you're sneaking).
const RUN_DIST := 90.0
## Further behind than this (more than half a screen), or stuck, he's caught
## up from out of sight.
const CATCH_UP := 360.0
## After a catch-up, this long to run in before he can be moved again.
const CATCH_UP_GRACE := 2.5
const STUCK_TIME := 1.5
## Stuck while you can see him: he's moved anyway after this long.
const STUCK_VISIBLE := 4.0
const HIDE_RANGE := 80.0
const DOOR_BEAT := 0.45
const SAME_FLOOR := 30.0
const VAULT_TIME := 0.6
const MANTLE_TIME := 0.7
const LADDER_SPEED := 34.0
const STAIR_SPEED := 44.0
const HISTORY_EVERY := 0.2
const HISTORY_MAX := 60

## His sheets: hood down indoors, hood up outside.
@export var indoor_sheet := "jamie"
@export var outdoor_sheet := "jamie_hood"

var mode := Mode.FOLLOW
## Set by the story (beat d). Saved.
var scratched := false
var player: Player = null
var trail: Array[Dictionary] = []
var spot: HidingSpot = null
## From the sheet's json: how far behind you he walks for the hands to meet.
var hold_gap := 15.0

var _before_hide := Mode.FOLLOW
var _step := {}
var _step_t := 0.0
var _history: Array[Vector2] = []
var _hist_t := 0.0
var _stuck_t := 0.0
var _best_gap := INF
var _last_x := 0.0
var _joined := false
var _hide_at := Vector2.ZERO
var _settled := false
var _grace_t := 0.0

@onready var h: Human = owner


## Start following this player.
func attach(p: Player) -> void:
	player = p
	p.traversed.connect(_on_traversed)
	p.hid.connect(_on_player_hid)
	p.unhid.connect(_on_player_unhid)
	hold_gap = float(h.visual.meta("hold_gap", hold_gap))
	_update_hood()


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	_record(delta)
	_grace_t = maxf(0.0, _grace_t - delta)
	_update_hood()
	match mode:
		Mode.SCRIPTED:
			return
		Mode.HIDE:
			_hide_tick()
		_:
			_follow_tick(delta)


# ------------------------------------------------------------------- hands

## Can you take (or let go of) his hand right now?
func can_hold() -> bool:
	return player != null and mode in [Mode.FOLLOW, Mode.HOLD] and _step.is_empty() \
			and player.state == Player.State.NORMAL and h.lane == player.lane \
			and absf(h.global_position.y - player.global_position.y) < SAME_FLOOR


func is_holding() -> bool:
	return mode == Mode.HOLD


func toggle_hand() -> void:
	if mode == Mode.HOLD:
		set_hand(false)
	elif mode == Mode.FOLLOW:
		set_hand(true)


func set_hand(on: bool) -> void:
	if on == (mode == Mode.HOLD) or mode in [Mode.HIDE, Mode.SCRIPTED]:
		return
	mode = Mode.HOLD if on else Mode.FOLLOW
	player.hand_mode = on
	if not on:
		_set_joined(false)
	AudioDirector.play_at("hand_take" if on else "hand_let", h.global_position, -9.0 if on else -13.0, 0.05)
	hand_changed.emit(on)


func _set_joined(on: bool) -> void:
	if on == _joined:
		return
	_joined = on
	h.holding = on
	if player != null:
		player.hand_joined = on
	if not on:
		h.halt()


# ------------------------------------------------------------------ follow

func _on_traversed(step: Dictionary) -> void:
	# Where you stood before a fence, a door or a ledge is on the far side of
	# it: never a place to catch him up to (he'd be stuck behind it).
	_history.clear()
	if mode == Mode.SCRIPTED:
		return
	trail.append(step)


func _follow_tick(delta: float) -> void:
	if not _step.is_empty():
		_run_step(delta)
		return
	h.pose = ""
	if player.is_dead():
		_set_joined(false)
		h.halt()
		return
	# Somewhere you went: go there, the same way.
	if not trail.is_empty():
		_set_joined(false)
		var st: Dictionary = trail[0]
		var from: Vector2 = st.from
		if Lanes.of(from.y) != h.lane:
			_catch_up(delta, true)
			return
		var dx := from.x - h.global_position.x
		if absf(dx) <= 3.0:
			h.halt()
			_begin_step(trail.pop_front())
			return
		h.move_to(from.x, _speed_for(absf(player.global_position.x - h.global_position.x) + 40.0))
		_watch_stuck(delta, absf(dx))
		return
	# Somewhere you are, with no trail to get there (a load, a sequence).
	if player.lane != h.lane or absf(player.global_position.y - h.global_position.y) > 60.0:
		_set_joined(false)
		_catch_up(delta, true)
		return
	var holding := mode == Mode.HOLD and not player.is_crouching()
	var gap := hold_gap if mode == Mode.HOLD else FOLLOW_GAP
	var want := player.global_position.x - player.facing * gap
	var dx := want - h.global_position.x
	h.crouching = player.is_crouching()
	if holding and player.state == Player.State.NORMAL and player.is_on_floor() and h.is_on_floor():
		if absf(dx) <= 4.0:
			# Hand in hand: pinned to you, moving at your speed.
			h.global_position.x = want
			h.set_facing(player.facing)
			h.drive(player.velocity.x)
			_set_joined(true)
			_stuck_t = 0.0
			return
		_set_joined(false)
		h.move_to(want, 110.0 if absf(dx) < 50.0 else _speed_for(absf(dx)))
		return
	_set_joined(false)
	if absf(dx) > SLACK:
		h.move_to(want, _speed_for(absf(dx)))
		_watch_stuck(delta, absf(dx))
	else:
		h.halt()
		h.set_facing(player.facing)
		_stuck_t = 0.0


## How fast to go when he's `lag` px behind, and how (the gait is the noise).
func _speed_for(lag: float) -> float:
	if player.is_crouching():
		h.crouching = true
		h.gait = "sneak"
		return 24.0 if lag < 60.0 else 40.0          # quiet, even when behind
	h.crouching = false
	if player.motor.sprinting or lag > RUN_DIST:
		h.gait = "sprint"
		return 100.0
	h.gait = "walk"
	return 56.0 if lag > FOLLOW_GAP + 12.0 else Human.SPEED.walk


## No progress toward where he's going for a while, or far too far behind.
## Stuck means not getting anywhere: walking into something with no step for
## it. Keeping pace with you (the gap holding steady) isn't stuck.
func _watch_stuck(delta: float, gap: float) -> void:
	var moved := absf(h.global_position.x - _last_x) > 0.2
	_last_x = h.global_position.x
	if gap < _best_gap - 2.0 or moved:
		_best_gap = minf(_best_gap, gap)
		_stuck_t = 0.0
	else:
		_stuck_t += delta
	var lag := absf(player.global_position.x - h.global_position.x)
	if (_stuck_t >= STUCK_TIME or lag > CATCH_UP) and _grace_t <= 0.0:
		_catch_up(delta, false)


## Put him back behind you, from somewhere you can't see. `now`: no point
## waiting (he can't get there from where he is).
func _catch_up(_delta: float, now: bool) -> void:
	if _on_screen(h.global_position) and not now and _stuck_t < STUCK_VISIBLE:
		return
	var pos := _catch_up_point()
	h.place(pos)
	_grace_t = CATCH_UP_GRACE
	trail.clear()
	_step = {}
	h.frozen = false
	_stuck_t = 0.0
	_best_gap = INF


## The nearest place you stood on your floor that's out of sight, so he runs
## in from just off screen. Failing that (you've been standing still), the
## furthest one; failing that, right behind you. Only places since your last
## door, fence or ledge (the history starts over at each), so there's never
## anything between him and you.
func _catch_up_point() -> Vector2:
	var you := player.global_position
	var best := Vector2.INF
	var far := Vector2.INF
	for q in _history:
		if Lanes.of(q.y) != player.lane or absf(q.y - you.y) >= SAME_FLOOR:
			continue
		var d := q.distance_to(you)
		if not _on_screen(q) and (best == Vector2.INF or d < best.distance_to(you)):
			best = q
		if d > 30.0 and (far == Vector2.INF or d > far.distance_to(you)):
			far = q
	if best != Vector2.INF:
		return best
	if far != Vector2.INF:
		return far
	return you - Vector2(player.facing * FOLLOW_GAP, 0)


func _record(delta: float) -> void:
	_hist_t -= delta
	if _hist_t > 0.0 or player.state != Player.State.NORMAL or not player.is_on_floor():
		return
	_hist_t = HISTORY_EVERY
	if _history.is_empty() or _history[-1].distance_to(player.global_position) > 6.0:
		_history.append(player.global_position)
		if _history.size() > HISTORY_MAX:
			_history.pop_front()


func _on_screen(pos: Vector2, margin := 8.0) -> bool:
	var vp := h.get_viewport()
	var r := vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()
	return r.grow(-margin).has_point(pos + Vector2(0, -12))


# ------------------------------------------------------------------- steps

func _begin_step(st: Dictionary) -> void:
	_step = st
	_step_t = 0.0
	match str(st.kind):
		"door":
			h.halt()
		"vault", "mantle":
			_step["start"] = h.global_position
			h.set_facing(int(signf((st.to as Vector2).x - h.global_position.x)))
			h.frozen = true
			h.hold_anim("mantle")
			h.visual.play("mantle", 1.0, true)
			AudioDirector.play_at("creak", h.global_position, -16.0, 0.15)
		"path":
			var cp := st.path as ClimbPath
			if cp == null or not is_instance_valid(cp):
				_step = {}
				return
			_step["t"] = float(st.from_t)
			h.frozen = true
			h.place(cp.point_at(float(st.from_t)))
		"drop":
			h.drop_through()
			_step = {}
		_:
			_step = {}


func _run_step(delta: float) -> void:
	match str(_step.kind):
		"door":
			_step_t += delta
			if _step_t >= DOOR_BEAT:
				var d := _step.get("door") as LaneDoor
				if d != null and is_instance_valid(d):
					AudioDirector.play_at(d.sound, d.global_position, -14.0)
				h.place(_step.to)
				_end_step()
		"vault", "mantle":
			var dur := VAULT_TIME if _step.kind == "vault" else MANTLE_TIME
			_step_t = minf(1.0, _step_t + delta / dur)
			h.global_position = _arc(_step.start, _step.to, float(_step.peak), _step_t, _step.kind == "vault")
			if _step_t >= 1.0:
				h.place(_step.to)
				_end_step()
		"path":
			var cp := _step.path as ClimbPath
			if cp == null or not is_instance_valid(cp):
				_end_step()
				return
			var along := cp.top_global() - cp.bottom_global()
			var speed := LADDER_SPEED if cp.kind == "ladder" else STAIR_SPEED
			var goal := float(_step.to_t)
			var t := move_toward(float(_step.t), goal, speed * delta / maxf(1.0, along.length()))
			_step["t"] = t
			h.global_position = cp.point_at(t)
			if cp.kind == "ladder":
				h.hold_anim("climb")
			else:
				h.set_facing(int(signf(along.x * signf(goal - float(_step.from_t)))))
				h.hold_anim("walk")
			if t == goal:
				h.place(cp.point_at(goal))
				_end_step()
		_:
			_end_step()


func _end_step() -> void:
	_step = {}
	h.frozen = false
	h.hold_anim("")
	_stuck_t = 0.0
	_best_gap = INF


## The same arcs you take: a vault crests by the middle and drops; a mantle
## pulls up first, then in over the edge.
func _arc(a: Vector2, b: Vector2, peak: float, t: float, vault: bool) -> Vector2:
	if vault:
		var e := t * t * (3.0 - 2.0 * t)
		var y := lerpf(a.y, peak, sin(PI * minf(t, 0.5))) if t < 0.5 else lerpf(peak, b.y, (t - 0.5) * 2.0)
		return Vector2(lerpf(a.x, b.x, e), y)
	var ex := clampf((t - 0.45) / 0.55, 0.0, 1.0)
	var my := lerpf(a.y, peak, minf(1.0, t / 0.6)) if t < 0.6 else lerpf(peak, b.y, (t - 0.6) / 0.4)
	return Vector2(lerpf(a.x, b.x, ex), my)


# -------------------------------------------------------------------- hide

func _on_player_hid(s: Node) -> void:
	if mode in [Mode.SCRIPTED, Mode.HIDE] or h.lane != player.lane or not _step.is_empty():
		return
	_before_hide = mode
	_set_joined(false)
	mode = Mode.HIDE
	trail.clear()
	_settled = false
	spot = _pick_spot(s as HidingSpot)
	if spot == null:
		_hide_at = player.global_position - Vector2(player.facing * 12, 0)
	elif spot == s:
		_hide_at = spot.hide_global() - Vector2(spot.face * 10, 0)
	else:
		_hide_at = spot.hide_global()
	if spot != null:
		spot.guest = h          # claimed now, so nobody else takes it


func _on_player_unhid() -> void:
	if mode != Mode.HIDE:
		return
	if spot != null and is_instance_valid(spot):
		spot.guest = null
		if _settled:
			h.place(spot.exit_global() - Vector2(spot.face * 8, 0))
	spot = null
	h.frozen = false
	h.z_index = 0
	h.visual.modulate = Color.WHITE
	h.hold_anim("")
	h.crouching = false
	mode = _before_hide


func _hide_tick() -> void:
	if _settled:
		return
	var dx := _hide_at.x - h.global_position.x
	if absf(dx) > 2.0 and absf(_hide_at.y - h.global_position.y) < 60.0:
		h.gait = "walk"
		h.crouching = false
		h.move_to(_hide_at.x, 72.0)
		return
	_settled = true
	h.place(_hide_at)
	# Tucked in (behind a car the spot can be below the pavement line): he
	# stays exactly there, like you do, until you come out.
	h.frozen = true
	if spot != null:
		h.z_index = spot.hidden_z
		h.set_facing(spot.face)
		h.visual.modulate = Color(0.5, 0.5, 0.55)
		h.hold_anim(spot.pose if h.visual.has_anim(spot.pose) else "crouch")
		if spot.sound != "":
			AudioDirector.play_at(spot.sound, spot.global_position, -16.0)
	else:
		h.set_facing(player.facing)
		h.hold_anim("huddle")


## With you if there's room; else the nearest free spot near you.
func _pick_spot(s: HidingSpot) -> HidingSpot:
	if s != null and s.capacity >= 2 and s.guest == null:
		return s
	var best: HidingSpot = null
	var best_d := HIDE_RANGE
	for n in get_tree().get_nodes_in_group("hiding_spots"):
		var hs := n as HidingSpot
		if hs == null or hs == s or hs.occupant != null or not hs.has_room_for_guest():
			continue
		if Lanes.of(hs.global_position.y) != player.lane or absf(hs.global_position.y - player.global_position.y) > 40.0:
			continue
		var d := absf(hs.global_position.x - player.global_position.x)
		if d < best_d:
			best_d = d
			best = hs
	return best


# ------------------------------------------------------------- sequences

## A sequence takes him over: nothing here moves him until release().
func script_take() -> void:
	if mode == Mode.HIDE:
		_on_player_unhid()
	if mode == Mode.HOLD:
		player.hand_mode = false
	_set_joined(false)
	mode = Mode.SCRIPTED
	trail.clear()
	_step = {}
	h.frozen = false


func script_release(hold := false) -> void:
	h.hold_anim("")
	mode = Mode.FOLLOW
	trail.clear()
	if hold:
		set_hand(true)


# -------------------------------------------------------------------- misc

func _update_hood() -> void:
	h.visual.set_sheet(indoor_sheet if h.lane == Lanes.INTERIOR else outdoor_sheet)


func save_state() -> Dictionary:
	var held := mode == Mode.HOLD or (mode == Mode.HIDE and _before_hide == Mode.HOLD)
	return {"pos": SaveManager.v2a(h.global_position), "facing": h.facing, "hold": held, "scratched": scratched}


func load_state(d: Dictionary) -> void:
	h.place(SaveManager.a2v(d.get("pos"), h.global_position))
	h.set_facing(int(d.get("facing", 1)))
	scratched = bool(d.get("scratched", false))
	trail.clear()
	_step = {}
	mode = Mode.FOLLOW
	if bool(d.get("hold", false)):
		mode = Mode.HOLD
		player.hand_mode = true
