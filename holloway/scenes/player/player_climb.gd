class_name PlayerClimb
extends Node
## Getting over and up things:
##   vault    a garden fence: [jump] near it, over and down the other side (noisy)
##   mantle   a shed roof, a low roof, a wall top: [jump] near its edge and pull
##            up onto it (if it's low enough: MAX_REACH)
##   path     a ladder or the stairs: [up] at the bottom or [down] at the top,
##            then up/down (stairs: left/right too) along it
## Ledges and paths live in the world (Ledge, ClimbPath); Reach finds them.

const MAX_REACH := 72.0         # highest ledge above the feet that can be pulled up to
const VAULT_TIME := 0.5
const MANTLE_TIME := 0.6
const LADDER_SPEED := 40.0
const STAIR_SPEED := 46.0

var mode := ""                  # "", "vault", "mantle", "path"
var _t := 0.0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _peak := 0.0
var _path: ClimbPath = null
var _path_t := 0.0
var _path_from := 0.0
var _stride := 0.0

@onready var p: Player = owner


## Called each NORMAL frame before the motor. True if a climb started.
func try_start() -> bool:
	if not p.is_on_floor():
		return false
	if Input.is_action_just_pressed("jump"):
		var ledge := p.reach.best_ledge()
		if ledge != null:
			return _start_ledge(ledge)
		var path_end := p.reach.best_path_end(true)
		if path_end != null:
			_start_path(path_end, _near_top(path_end))
			return true
	if Input.is_action_just_pressed("move_up"):
		var cp := p.reach.best_path_end(false)
		if cp != null and not _near_top(cp):
			_start_path(cp, false)
			return true
	if Input.is_action_just_pressed("move_down"):
		var cp := p.reach.best_path_end(false)
		if cp != null and _near_top(cp):
			_start_path(cp, true)
			return true
	return false


func physics(delta: float) -> void:
	match mode:
		"vault", "mantle":
			_move_arc(delta)
		"path":
			_move_path(delta)
		_:
			p.state = Player.State.NORMAL


func abort() -> void:
	mode = ""
	_path = null


# ----------------------------------------------------------------- ledges

func _start_ledge(ledge: Ledge) -> bool:
	if not ledge.climbable:
		ledge.refuse()
		return false
	var top := ledge.top_global()
	var dir := signi(int(signf(top.x - p.global_position.x)))
	if dir == 0:
		dir = p.facing
	var rise := p.global_position.y - top.y
	if ledge.kind == "vault":
		mode = "vault"
		_from = p.global_position
		_to = Vector2(top.x + dir * ledge.land_distance, p.global_position.y)
		_peak = top.y - 6.0
	else:
		if rise > MAX_REACH or rise < 4.0:
			ledge.refuse()
			return false
		mode = "mantle"
		_from = p.global_position
		_to = Vector2(top.x + dir * 8.0, top.y)
		_peak = top.y - 4.0
	p.set_facing(dir)
	p.motor.crouching = false
	p.state = Player.State.CLIMBING
	p.velocity = Vector2.ZERO
	_t = 0.0
	p.visual.play("mantle", 1.0, true)
	p.traversed.emit({"kind": mode, "from": _from, "to": _to, "peak": _peak})
	NoiseManager.make(p.global_position, "vault", -1.0, p)
	AudioDirector.play_at("creak", p.global_position, -10.0, 0.15)
	return true


func _move_arc(delta: float) -> void:
	var dur := VAULT_TIME if mode == "vault" else MANTLE_TIME
	_t = minf(1.0, _t + delta / dur)
	var x := lerpf(_from.x, _to.x, _ease_x(_t))
	var y: float
	if mode == "vault":
		# Up to the crest by the middle, down the far side.
		y = lerpf(_from.y, _peak, sin(PI * minf(_t, 0.5))) if _t < 0.5 else lerpf(_peak, _to.y, (_t - 0.5) * 2.0)
	else:
		# Pull up first, then in over the edge.
		y = lerpf(_from.y, _peak, minf(1.0, _t / 0.6)) if _t < 0.6 else lerpf(_peak, _to.y, (_t - 0.6) / 0.4)
	p.global_position = Vector2(x, y)
	if _t >= 1.0:
		p.global_position = _to
		mode = ""
		p.state = Player.State.NORMAL
		p.velocity = Vector2.ZERO
		p.motor.landed_quietly()


func _ease_x(t: float) -> float:
	if mode == "mantle":
		return clampf((t - 0.45) / 0.55, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


# ----------------------------------------------------------------- paths

func _near_top(cp: ClimbPath) -> bool:
	return p.global_position.distance_to(cp.top_global()) < p.global_position.distance_to(cp.bottom_global())


func _start_path(cp: ClimbPath, from_top: bool) -> void:
	mode = "path"
	_path = cp
	_path_t = 1.0 if from_top else 0.0
	_path_from = _path_t
	p.state = Player.State.CLIMBING
	p.velocity = Vector2.ZERO
	p.motor.crouching = false
	p.global_position = cp.point_at(_path_t)
	p.visual.play("climb" if cp.kind == "ladder" else "idle")


func _move_path(delta: float) -> void:
	if _path == null or not is_instance_valid(_path):
		mode = ""
		p.state = Player.State.NORMAL
		return
	var axis := p.input_y()
	var along := _path.top_global() - _path.bottom_global()
	if _path.kind == "stairs" and absf(p.input_x()) > 0.1:
		# Left/right walks the stairs in their direction.
		axis = -p.input_x() * signf(along.x)
	var speed := LADDER_SPEED if _path.kind == "ladder" else STAIR_SPEED
	var dt := -axis * speed * delta / maxf(1.0, along.length())
	_path_t += dt
	if _path_t > 1.0 or _path_t < 0.0:
		var end_t := clampf(_path_t, 0.0, 1.0)
		p.global_position = _path.point_at(end_t)
		if end_t != _path_from:
			p.traversed.emit({"kind": "path", "path": _path, "from_t": _path_from, "to_t": end_t,
					"from": _path.point_at(_path_from), "to": p.global_position})
		mode = ""
		_path = null
		p.state = Player.State.NORMAL
		return
	p.global_position = _path.point_at(_path_t)
	var moving := absf(dt) > 0.0
	if _path.kind == "ladder":
		p.visual.play("climb", 1.0 if moving else 0.0)
	else:
		if moving:
			p.set_facing(int(signf(along.x * signf(dt))))
		p.visual.play("walk" if moving else "idle")
	if moving:
		_stride += absf(dt) * along.length()
		if _stride > 14.0:
			_stride = 0.0
			NoiseManager.make(p.global_position, "step_walk", 50.0, p)
			AudioDirector.play_at("creak" if _path.kind == "stairs" else "step", p.global_position, -18.0, 0.2)
