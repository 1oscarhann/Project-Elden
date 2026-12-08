extends CanvasLayer
## Post effects over the world, under the UI (Night Shift's PostFX). Grain,
## vignette, desaturation with red kept; the damage edge when the player's hurt or
## held. Values per lane: the street is greyest, inside is a touch warmer.

const LANE_FX := {
	# lane: [grain, vignette, desaturate]
	Lanes.STREET: [0.07, 0.62, 0.42],
	Lanes.GARDEN: [0.075, 0.66, 0.45],
	Lanes.INTERIOR: [0.065, 0.58, 0.34],
}

var _damage := 0.0
var _held := false
var _t := 0.0

@onready var rect: ColorRect = $Screen


func _ready() -> void:
	add_to_group("post_fx")
	set_lane(Lanes.STREET)


func set_lane(lane: int) -> void:
	var fx: Array = LANE_FX.get(lane, LANE_FX[Lanes.STREET])
	var mat := rect.material as ShaderMaterial
	var tw := create_tween().set_parallel()
	for i in 3:
		var key: String = ["grain", "vignette", "desaturate"][i]
		tw.tween_method(func(v): mat.set_shader_parameter(key, v), float(mat.get_shader_parameter(key)), fx[i], 0.8)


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
