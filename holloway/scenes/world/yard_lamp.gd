@tool
class_name YardLamp
extends Node2D
## The farm's yard lamp: a mercury lamp on a creosoted pole, left on by
## whoever left. The node sits at the foot of the pole; the art is
## farm/yard_lamp (34x120; its .json gives the foot and the lens). Cold,
## green-white light that throws shadows, and a pool on the yard with an
## edge, like a streetlight's but colder and smaller. It hums.
##   dying: it flickers (the tube going), like a dying streetlight.

const ART := "res://art/farm/yard_lamp"
const MERCURY := Color(0.82, 0.9, 0.92)

@export var on := true
@export var dying := false

var lamp: Lamp
var pool: Lamp
var _glow: ColorRect


func _ready() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(ART + ".json"))
	var spec: Dictionary = d if d is Dictionary else {"size": [34, 120], "foot": [6, 120], "lens": [28, 15]}
	var foot: Array = spec.foot
	var lens: Array = spec.lens
	var origin := Vector2(-float(foot[0]), -float(foot[1]))
	var s := Sprite2D.new()
	s.texture = load(ART + ".tres")
	s.centered = false
	s.position = origin
	add_child(s)
	var lp := origin + Vector2(float(lens[0]), float(lens[1]))
	_glow = ColorRect.new()
	_glow.color = MERCURY.lerp(Color.WHITE, 0.4)
	_glow.position = lp + Vector2(-2, 0)
	_glow.size = Vector2(4, 1)
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_glow.material = mat
	_glow.visible = on
	add_child(_glow)
	if Engine.is_editor_hint():
		return
	lamp = Lamp.new()
	lamp.position = lp + Vector2(0, 3)
	lamp.radius = 200.0
	lamp.strength = 0.8
	lamp.color = MERCURY
	lamp.energy = 1.8
	lamp.height = 50.0
	lamp.shadow_enabled = true
	lamp.shadow_color = Color(0, 0, 0, 0.85)
	lamp.flicker = "sodium" if dying else "none"
	lamp.lit = on
	add_child(lamp)
	pool = Lamp.new()
	pool.position = Vector2(lp.x, 10)
	pool.scale = Vector2(1.0, 0.42)
	pool.radius = 140.0
	pool.falloff = "pool"
	pool.strength = 0.5
	pool.color = MERCURY
	pool.energy = 1.6
	pool.height = 110.0
	pool.lit = on
	add_child(pool)


func set_on(v: bool) -> void:
	on = v
	_glow.visible = v
	if lamp != null:
		lamp.set_lit(v)
		pool.set_lit(v)


## A dying tube's pool dips with it.
func _process(_delta: float) -> void:
	if not dying or lamp == null or not on:
		return
	pool.energy = 1.6 * lamp.energy / 1.8
	_glow.modulate.a = clampf(lamp.energy / 1.8, 0.2, 1.0)
