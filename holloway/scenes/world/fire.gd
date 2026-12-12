@tool
class_name Fire
extends Node2D
## A fire (the burnt car on the bypass, a bin, a barrel). The node sits at
## the base of the flames. The flames are art/jam/fire (8 frames of 40x56,
## unshaded: fire makes its own light); smoke (art/jam/smoke, 8 of 48x80)
## rolls up off them and is lit only by the fire under it, so it shows warm
## at the bottom and vanishes into the dark. The light is a Lamp ("fire"
## flicker, throws shadows), so it counts for LightSense: standing by a
## fire, you're seen.

const FLAMES := "res://art/jam/fire.tres"
const SMOKE := "res://art/jam/smoke.tres"
const ORANGE := Color(1.0, 0.56, 0.24)

@export var lit := true
## Light reach and how hard it's burning (scales the light, not the art).
@export var radius := 150.0
@export var power := 1.0
@export var smoke := true

var lamp: Lamp
var pool: Lamp
var _flames: Sprite2D
var _smoke: Sprite2D
var _t := 0.0
var _frame := 0.0


func _ready() -> void:
	if smoke:
		_smoke = Sprite2D.new()
		_smoke.texture = load(SMOKE)
		_smoke.hframes = 8
		_smoke.centered = false
		_smoke.position = Vector2(-24, -118)
		_smoke.modulate = Color(1, 1, 1, 0.8)
		add_child(_smoke)
	_flames = Sprite2D.new()
	_flames.texture = load(FLAMES)
	_flames.hframes = 8
	_flames.centered = false
	_flames.position = Vector2(-20, -54)
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_flames.material = mat
	add_child(_flames)
	_frame = randf() * 8.0
	if Engine.is_editor_hint():
		return
	lamp = Lamp.new()
	lamp.name = "FireLight"
	lamp.position = Vector2(0, -22)
	lamp.radius = radius
	lamp.strength = 0.8
	lamp.color = ORANGE
	lamp.energy = 2.6 * power
	lamp.height = 56.0               # high enough to light faces, not just rake the road
	lamp.flicker = "fire"
	lamp.shadow_enabled = true
	lamp.shadow_color = Color(0, 0, 0, 0.8)
	add_child(lamp)
	# A warm patch on the ground round it, flickering with it.
	pool = Lamp.new()
	pool.name = "FirePool"
	pool.position = Vector2(0, 6)
	pool.scale = Vector2(1.0, 0.42)
	pool.radius = radius * 0.8
	pool.strength = 0.4
	pool.color = ORANGE
	pool.energy = 1.4 * power
	pool.height = 110.0
	add_child(pool)
	set_lit(lit)


func is_lit() -> bool:
	return lit


func set_lit(on: bool) -> void:
	lit = on
	_flames.visible = on
	if _smoke != null:
		_smoke.visible = on
	if lamp != null:
		lamp.set_lit(on)
		pool.set_lit(on)


func _process(delta: float) -> void:
	if not lit:
		return
	_t += delta
	# Flames at a ragged 10-14 fps; smoke slower, rolling.
	_frame = fmod(_frame + delta * randf_range(10.0, 14.0), 8.0)
	_flames.frame = int(_frame)
	if _smoke != null:
		_smoke.frame = int(fmod(_t * 5.0, 8.0))
	if pool != null:
		pool.energy = 1.4 * power * lamp.energy / (2.6 * power)
