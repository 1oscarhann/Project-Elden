class_name ThrowArc
extends Node2D
## The aiming arc: a dotted parabola from the hand to where it'll land (the
## first thing it would hit). Unshaded, faint: readable in the dark without
## being a HUD.

const STEP := 0.04
const STEPS := 60

var _points: PackedVector2Array = []


func _ready() -> void:
	top_level = true
	z_index = 30
	visible = false
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat


func show_arc(from: Vector2, vel: Vector2, gravity: float) -> void:
	global_position = Vector2.ZERO
	_points.clear()
	var space := get_world_2d().direct_space_state
	var pos := from
	var v := vel
	_points.append(pos)
	for i in STEPS:
		var nv := v + Vector2(0, gravity * STEP)
		var npos := pos + (v + nv) * 0.5 * STEP
		var q := PhysicsRayQueryParameters2D.create(pos, npos, Layers.WORLD | (Layers.PLATFORM if nv.y > 0.0 else 0))
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			_points.append(hit.position)
			break
		_points.append(npos)
		pos = npos
		v = nv
	queue_redraw()


## Dots every DOT_GAP px along the path (not per physics step, so a fast
## throw doesn't thin out to nothing), fading towards the far end.
const DOT_GAP := 5.0


func _draw() -> void:
	if _points.size() < 2:
		return
	var total := 0.0
	for i in range(1, _points.size()):
		total += _points[i].distance_to(_points[i - 1])
	var walked := 0.0
	var next_dot := DOT_GAP
	for i in range(1, _points.size()):
		var a := _points[i - 1]
		var b := _points[i]
		var seg := a.distance_to(b)
		while seg > 0.0 and next_dot <= walked + seg:
			var at := a.lerp(b, (next_dot - walked) / seg)
			var fade := 1.0 - 0.5 * next_dot / maxf(total, 1.0)
			draw_rect(Rect2(at.round(), Vector2.ONE), Color(0.88, 0.86, 0.8, 0.8 * fade))
			next_dot += DOT_GAP
		walked += seg
	var end := _points[_points.size() - 1].round()
	draw_rect(Rect2(end - Vector2(1, 1), Vector2(3, 3)), Color(0.88, 0.86, 0.8, 0.75), false, 1.0)
