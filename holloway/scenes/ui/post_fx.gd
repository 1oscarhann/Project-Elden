extends CanvasLayer
## Post effects over the world, under the UI (Night Shift's PostFX). Grain,
## vignette, desaturation with red kept; the damage edge when the player's hurt or
## held. Values per lane: the street is greyest, inside is a touch warmer.
## The time of day (TimeOfDay calls set_phase): at dawn a cold haze lifts the
## darks and flattens the contrast, and it's greyer still; indoors, half that.

const LANE_FX := {
	# lane: [grain, vignette, desaturate]
	Lanes.STREET: [0.07, 0.62, 0.42],
	Lanes.GARDEN: [0.075, 0.66, 0.45],
	Lanes.INTERIOR: [0.065, 0.58, 0.34],
}

const DAWN_HAZE := 0.2           # outside; inside gets half
const DAWN_GREY := 0.14          # extra desaturation at dawn, outside

var _damage := 0.0
var _held := false
var _t := 0.0
var _lane := Lanes.STREET
var _phase := "night"
var _tw: Tween                   # the one easing now (a new lane or phase replaces it)

@onready var rect: ColorRect = $Screen


func _ready() -> void:
	add_to_group("post_fx")
	set_lane(Lanes.STREET)


func set_lane(lane: int) -> void:
	_lane = lane
	_apply(0.8)


## "dawn" or "night" (from TimeOfDay). Eases over `secs` (0 snaps).
func set_phase(p: String, secs := 0.0) -> void:
	_phase = p
	_apply(secs)


func _apply(secs: float) -> void:
	var fx: Array = (LANE_FX.get(_lane, LANE_FX[Lanes.STREET]) as Array).duplicate()
	var haze := 0.0
	if _phase == "dawn":
		var k := 0.5 if _lane == Lanes.INTERIOR else 1.0
		haze = DAWN_HAZE * k
		fx[2] = minf(1.0, float(fx[2]) + DAWN_GREY * k)
	fx.append(haze)
	var mat := rect.material as ShaderMaterial
	var keys := ["grain", "vignette", "desaturate", "haze"]
	if _tw != null and _tw.is_valid():
		_tw.kill()              # or it'd carry on easing to the old lane's or phase's values
	if secs <= 0.0:
		for i in keys.size():
			mat.set_shader_parameter(keys[i], fx[i])
		return
	_tw = create_tween().set_parallel()
	for i in keys.size():
		var key: String = keys[i]
		var from: Variant = mat.get_shader_parameter(key)
		_tw.tween_method(func(v): mat.set_shader_parameter(key, v), float(from if from != null else 0.0), fx[i], secs)


func hurt(amount: float) -> void:
	_damage = clampf(_damage + amount / 40.0, 0.0, 1.0)


func set_held(on: bool) -> void:
	_held = on


func _process(delta: float) -> void:
	_t += delta
	var target := 0.0
	if _held:
		target = 0.55 + 0.12 * sin(_t * 9.0)
	_damage = maxf(target, move_toward(_damage, 0.0, delta * 0.8))
	(rect.material as ShaderMaterial).set_shader_parameter("damage", _damage)
