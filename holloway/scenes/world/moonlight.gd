class_name Moonlight
extends DirectionalLight2D
## The moon over the open country (no streetlights out here): a cold light
## from high on the left that picks out every normal map: tops and left
## edges catch it, the rest stays dark. Over the darkness (CanvasModulate),
## under every real lamp. It's outside only: when the camera's in the
## inside lane (a cross-section) it fades out, and the house's own window
## lights do the moon's work in there.
##   phase "night": thin, blue-white.  "dawn": grey, weak and from high up: it
##   barely models anything (the light is everywhere at dawn, from nowhere).
## Not a light source for stealth: LightSense's AMBIENT is the moon.
## Distant scenery sets light_mask = DISTANT: lit by the moon, never by a
## lamp in the foreground (a yard lamp doesn't light a field 200 m off).

const PHASES := {
	# phase: [colour, energy, height (0 = raking, 1 = straight down)]
	"night": [Color(0.6, 0.68, 0.92), 2.2, 0.5],
	"dawn": [Color(0.74, 0.77, 0.84), 1.15, 0.85],
}

## Light-mask bit for distant scenery (the field beyond the hedge, the hill):
## the moon lights it, near lamps (light mask 1 only) don't.
const DISTANT := 2

@export_enum("night", "dawn") var phase := "night":
	set(v):
		phase = v
		_apply()
## Which lanes it shines on (Lanes.STREET, Lanes.GARDEN by default).
@export var lanes: Array[int] = [0, 1]

var _target := 0.0


func _ready() -> void:
	rotation_degrees = -32.0           # from the upper left, down to the right
	blend_mode = Light2D.BLEND_MODE_ADD
	shadow_enabled = false
	range_item_cull_mask = 1 | DISTANT
	_apply()
	energy = _target


func _apply() -> void:
	var p: Array = PHASES.get(phase, PHASES.night)
	color = p[0]
	_target = p[1]
	height = p[2]


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	var outside := cam == null or Lanes.of(cam.get_screen_center_position().y) in lanes
	var want := _target if outside else 0.0
	energy = move_toward(energy, want, delta * 3.0)
	enabled = energy > 0.001
