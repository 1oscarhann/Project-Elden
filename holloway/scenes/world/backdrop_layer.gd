class_name BackdropLayer
extends Parallax2D
## One layer of an area's distance (a sky, far hills, the town's roofs, the
## line's camp, the valley) that only belongs to part of the journey, or to
## one time of day. It fades in and out by where the camera is (x_from..x_to,
## over fade_px either side) and by TimeOfDay.current (phase).
##
## Areas without a TimeOfDay (hazel road) use plain Parallax2D layers.

@export_enum("any", "night", "dawn") var phase := "any"
## The camera centre's x range where the layer is fully there.
@export var x_from := -100000.0
@export var x_to := 100000.0
## How far either side of the range it takes to fade out.
@export var fade_px := 240.0
## Seconds to fade in or out when the time of day changes.
@export var phase_fade := 2.0

var _phase_k := -1.0


func _process(delta: float) -> void:
	var want := 1.0 if (phase == "any" or phase == TimeOfDay.current) else 0.0
	if _phase_k < 0.0:
		_phase_k = want                   # the first frame: no fade from nothing
	else:
		_phase_k = move_toward(_phase_k, want, delta / maxf(phase_fade, 0.01))
	var k := _phase_k * _range_k()
	modulate.a = k
	visible = k > 0.003


func _range_k() -> float:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return 1.0
	var x := cam.get_screen_center_position().x
	if x < x_from:
		return smoothstep(x_from - fade_px, x_from, x)
	if x > x_to:
		return 1.0 - smoothstep(x_to, x_to + fade_px, x)
	return 1.0
