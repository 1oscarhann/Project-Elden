class_name CinematicCamera
extends Camera2D
## Frames the player like a film, not a platformer:
##   - the player sits a little below centre (the street's floor on the lower third)
##   - it looks ahead where they're going, more when they sprint, less when they
##     sneaks, and drifts there slowly (no snap on every turn)
##   - CameraZones clamp it (end of a street) or hold it still (a house)
##   - pixel-perfect: the position it renders from is always whole pixels
##   - zoom: whole numbers only (2x, 3x), so a texel is always a square of
##     whole pixels. It cuts, never eases. A CameraZone can ask for it (a
##     cross-section filling the screen); a scene can (the checkpoint, close).
## Night Shift's _update_camera / shake(), pulled out into its own node.

const LOOK_AHEAD := 44.0
const LOOK_SPRINT := 72.0
const LOOK_SNEAK := 22.0
const FRAME_Y := -46.0           # camera centre above the player's feet
const FOLLOW := 3.2              # how quickly it catches up (1/s)
const AHEAD_RATE := 1.4
const ZONE_BLEND := 2.5

var target: Node2D = null
var _ahead := 0.0
var _pos := Vector2.ZERO
var _shake := 0.0
var _fixed_blend := 0.0
## A sequence can point the camera somewhere else (INF = follow the target).
var focus := Vector2.INF
## A sequence's zoom (0: none, the zone's or 1). release_focus() drops it.
var scene_zoom := 0
var _zoom_now := 1


func _ready() -> void:
	add_to_group("camera")
	position_smoothing_enabled = false
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS


func snap() -> void:
	if target == null:
		return
	_ahead = 0.0
	_zoom_now = zoom_level()
	zoom = Vector2(_zoom_now, _zoom_now)
	_pos = _desired(true)
	global_position = (_pos * _zoom_now).round() / _zoom_now
	reset_smoothing()


## Look at a point (a sequence: the checkpoint, the truck) until release_focus().
func focus_on(pos: Vector2) -> void:
	focus = pos


func release_focus() -> void:
	focus = Vector2.INF
	scene_zoom = 0


## A scene's zoom (1 or less: back to normal), cut to on the next frame.
func set_scene_zoom(z: int) -> void:
	scene_zoom = maxi(z, 0)


## The zoom it should be at now: the scene's, else the zone's, else 1.
func zoom_level() -> int:
	if scene_zoom > 0:
		return scene_zoom
	if target != null and is_instance_valid(target):
		var zone := _zone()
		if zone != null and zone.zoom > 1:
			return zone.zoom
	return 1


func shake(amount: float) -> void:
	if Settings.screen_shake:
		_shake = maxf(_shake, amount)


func _physics_process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var z := zoom_level()
	if z != _zoom_now:
		# A cut: the new framing at once, no drift into it.
		_zoom_now = z
		zoom = Vector2(z, z)
		_ahead = 0.0
		_pos = _desired(true)
	var want := _desired(false)
	var zone := _zone()
	var k := 1.0 - exp(-FOLLOW * delta)
	if zone != null and zone.fixed:
		k = 1.0 - exp(-ZONE_BLEND * delta)
	_pos = _pos.lerp(want, k)
	var out := _pos
	if _shake > 0.05:
		out += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
		_shake = move_toward(_shake, 0.0, 12.0 * delta)
	global_position = (out * _zoom_now).round() / _zoom_now


func _desired(instant: bool) -> Vector2:
	if focus != Vector2.INF:
		return focus
	var p := target as Player
	var zone := _zone()
	if zone != null and zone.fixed:
		return zone.center_global()
	var look := LOOK_AHEAD
	if p != null:
		if p.motor.sprinting:
			look = LOOK_SPRINT
		elif p.motor.crouching:
			look = LOOK_SNEAK
		var dir := float(p.facing)
		if p.state == Player.State.HIDDEN:
			look = 0.0
		var goal := dir * look
		if instant:
			_ahead = goal
		else:
			_ahead = move_toward(_ahead, goal, AHEAD_RATE * look * get_physics_process_delta_time())
	var c := target.global_position + Vector2(_ahead, FRAME_Y)
	if zone != null:
		var half := get_viewport_rect().size * 0.5 / float(_zoom_now)
		var r := zone.rect()
		c.x = clampf(c.x, r.position.x + half.x, maxf(r.position.x + half.x, r.end.x - half.x))
		c.y = clampf(c.y, r.position.y + half.y, maxf(r.position.y + half.y, r.end.y - half.y))
	return c


func _zone() -> CameraZone:
	var best: CameraZone = null
	for z in get_tree().get_nodes_in_group("camera_zones"):
		var cz := z as CameraZone
		if cz.contains(target.global_position) and (best == null or cz.priority > best.priority):
			best = cz
	return best
