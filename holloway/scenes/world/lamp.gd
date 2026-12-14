class_name Lamp
extends PointLight2D
## A light that also counts for stealth: every Lamp is in "light_sources", so
## LightSense knows how lit a spot is (zombies see further into light).
## Builds its own soft round texture (LightTextures.radial), so scenes only set
## radius / colour / energy.
##   flicker: "none"    steady
##            "sodium"  a streetlight on its way out: rare dips
##            "candle"  small fast wobble
##            "tv"      jumpy cold flashes
##            "fire"    a burning car: fast and ragged, with flares
##            "dying"   a flat battery: it dims, yellows and stutters over
##                      `life` seconds, then goes out for good (`died`)

@export var radius := 120.0
## How much it counts for stealth, 0..1 (not its brightness on screen).
@export var strength := 0.8
@export_enum("none", "sodium", "candle", "tv", "fire", "dying") var flicker := "none"
## "dying" only: seconds of charge left (it only drains while lit).
@export var life := 30.0
@export var lit := true
## "soft": fades all the way out. "pool": a plateau with an edge (streetlight
## pools). "beam": a cone along +X (headlights), beam_deg wide.
@export_enum("soft", "pool", "beam") var falloff := "soft"
@export var beam_deg := 34.0

var light_radius: float:
	get:
		return radius
var light_strength: float:
	get:
		return strength * _charge

## A dying light gave out.
signal died

var _base_energy := 1.0
var _t := 0.0
var _dip := 0.0
var _target := 1.0
var _charge := 1.0                     # "dying": what's left, 1 -> 0
var _life0 := 1.0
var _base_color := Color.WHITE


func _ready() -> void:
	add_to_group("light_sources")
	if falloff == "beam":
		texture = LightTextures.cone(radius, beam_deg, 0)
		texture_scale = 1.0
	else:
		texture = LightTextures.pool(256) if falloff == "pool" else LightTextures.radial(256)
		texture_scale = radius * 2.0 / 256.0
	_base_energy = energy
	_base_color = color
	_life0 = maxf(life, 0.01)
	enabled = lit
	if height <= 0.0:
		height = 30.0


## Change what kind of light this is (a window's grey dawn becomes moonlight
## once the day's gone). Round lights only.
func restyle(new_radius: float, new_color: Color, new_energy: float, new_strength: float) -> void:
	radius = new_radius
	strength = new_strength
	_base_color = new_color
	_base_energy = new_energy
	color = new_color
	energy = new_energy
	if falloff != "beam":
		texture_scale = radius * 2.0 / 256.0


func is_lit() -> bool:
	return lit and enabled


## For LightSense: how much of this light reaches `pos` by direction (a beam
## only lights what's in front of it). 1 for round lights.
func reach_at(pos: Vector2) -> float:
	if falloff != "beam":
		return 1.0
	var fwd := global_transform.x.normalized()
	var to := pos - global_position
	if to.length() < 1.0:
		return 1.0
	var a := absf(fwd.angle_to(to))
	var half := deg_to_rad(beam_deg) * 0.5
	return clampf(1.0 - (a - half * 0.55) / (half * 0.45), 0.0, 1.0)


func set_lit(on: bool) -> void:
	lit = on
	enabled = on


func _process(delta: float) -> void:
	if flicker == "none" or not lit:
		return
	_t += delta
	match flicker:
		"sodium":
			_dip -= delta
			if _dip <= 0.0 and randf() < delta * 0.25:
				_dip = randf_range(0.05, 0.3)
			energy = _base_energy * (0.35 if _dip > 0.0 else 1.0)
		"candle":
			energy = _base_energy * (0.85 + 0.15 * sin(_t * 13.0) * sin(_t * 7.3 + 1.0))
		"tv":
			if fmod(_t, 0.12) < delta:
				energy = _base_energy * randf_range(0.45, 1.15)
				color = Color(0.55, 0.65, 0.85).lerp(Color(0.75, 0.78, 0.9), randf())
		"fire":
			# A new target every few frames, chased fast: ragged, never smooth.
			# Now and then a flare (a tyre catching, a tank venting).
			_dip -= delta
			if fmod(_t, 0.07) < delta:
				_target = randf_range(0.62, 1.05)
				if _dip <= 0.0 and randf() < 0.06:
					_dip = randf_range(0.15, 0.4)
			var flare := 0.35 if _dip > 0.0 else 0.0
			energy = lerpf(energy, _base_energy * (_target + flare), minf(1.0, delta * 18.0))
		"dying":
			life -= delta
			if life <= 0.0:
				life = 0.0
				_charge = 0.0
				set_lit(false)
				died.emit()
				return
			_charge = clampf(life / _life0, 0.0, 1.0)
			# Stutters: rare while there's charge, constant at the end.
			_dip -= delta
			if _dip <= 0.0 and randf() < delta * lerpf(6.0, 0.2, _charge):
				_dip = randf_range(0.04, 0.18)
			var level := 0.18 + 0.82 * sqrt(_charge)
			energy = _base_energy * level * (0.15 if _dip > 0.0 else 1.0)
			# A halogen on a flat battery goes brown before it goes.
			color = _base_color.lerp(Color(1.0, 0.62, 0.32), (1.0 - _charge) * 0.7)
