class_name ZombieNav
extends Node
## Getting a zombie somewhere in a world of lanes and floors:
##   other lane     walk to a LaneDoor that leads there and go through
##   other floor    walk to the end of a ClimbPath it can use (stairs, not
##                  ladders) and go up / down it
##   same floor     just walk
## go_to() returns true when it's there, or there's no way there (it gives up
## on that target: the brain decides what next).

const SAME_FLOOR := 30.0
const DOOR_DELAY := 0.7

var on_path := false
var _path: ClimbPath = null
var _path_t := 0.0
var _path_dir := 1.0
var _door: LaneDoor = null
var _door_t := 0.0

@onready var z: Zombie = owner


func cancel() -> void:
	on_path = false
	_path = null
	_door = null


func go_to(pos: Vector2, speed: float) -> bool:
	if on_path:
		_follow_path(speed)
		return false
	if _door != null:
		return _through_door()
	var my_lane := Lanes.of(z.global_position.y)
	var lane := Lanes.of(pos.y)
	if lane != my_lane:
		var d := LaneDoor.route(get_tree(), my_lane, lane, z.global_position.x)
		if d == null:
			return true
		if z.walk_to_x(d.global_position.x, speed):
			_door = d
			_door_t = DOOR_DELAY
			z.halt()
		return false
	if absf(pos.y - z.global_position.y) > SAME_FLOOR:
		var cp := _stairs_toward(pos)
		if cp == null:
			return z.walk_to_x(pos.x, speed)
		var start_top := absf(cp.top_global().y - z.global_position.y) < SAME_FLOOR
		var start := cp.top_global() if start_top else cp.bottom_global()
		if z.walk_to_x(start.x, speed):
			on_path = true
			_path = cp
			_path_t = 1.0 if start_top else 0.0
			_path_dir = -1.0 if start_top else 1.0
		return false
	return z.walk_to_x(pos.x, speed)


func _through_door() -> bool:
	_door_t -= get_physics_process_delta_time()
	if _door_t > 0.0:
		return false
	var d := _door
	_door = null
	if is_instance_valid(d):
		d.carry(z)
	return false


## Stairs in this lane with one end on our floor and the other nearer `pos`.
func _stairs_toward(pos: Vector2) -> ClimbPath:
	var best: ClimbPath = null
	var best_d := INF
	for n in get_tree().get_nodes_in_group("climb_paths"):
		var cp := n as ClimbPath
		if cp == null or cp.kind != "stairs" or Lanes.of(cp.global_position.y) != Lanes.of(z.global_position.y):
			continue
		var a := cp.bottom_global()
		var b := cp.top_global()
		var mine := a if absf(a.y - z.global_position.y) < SAME_FLOOR else (b if absf(b.y - z.global_position.y) < SAME_FLOOR else Vector2.INF)
		if mine == Vector2.INF:
			continue
		var other := b if mine == a else a
		if absf(other.y - pos.y) > absf(mine.y - pos.y):
			continue
		var d := absf(mine.x - z.global_position.x)
		if d < best_d:
			best_d = d
			best = cp
	return best


func _follow_path(speed: float) -> void:
	if _path == null or not is_instance_valid(_path):
		cancel()
		return
	var path_len := maxf(1.0, _path.bottom_global().distance_to(_path.top_global()))
	_path_t += _path_dir * speed * 0.8 * get_physics_process_delta_time() / path_len
	var pos := _path.point_at(clampf(_path_t, 0.0, 1.0))
	z.set_facing(int(signf(pos.x - z.global_position.x)) if absf(pos.x - z.global_position.x) > 0.01 else z.facing)
	z.place(pos)
	if _path_t >= 1.0 or _path_t <= 0.0:
		on_path = false
		_path = null
