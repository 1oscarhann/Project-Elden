@tool
class_name StreetLight
extends Node2D
## A sodium streetlight. The node sits at the foot of the pole; the art is
## street/streetlight (40x140, lens at 28..36, 18). Two lights: the lamp
## itself (casts shadows: cars and clutter throw dark onto the road) and a
## wide, bright pool on the ground with an edge, for contrast.

const SODIUM := Color(1.0, 0.68, 0.36)

@export var on := true
@export var dying := false            # flickers

var lamp: Lamp
var pool: Lamp


func _ready() -> void:
	var s := Sprite2D.new()
	s.texture = load("res://art/street/streetlight.tres")
	s.centered = false
	s.position = Vector2(-10, -140)
	add_child(s)
	# The lens glows whatever the darkness: unshaded.
	var glow := ColorRect.new()
	glow.color = SODIUM.lerp(Color.WHITE, 0.3)
	glow.position = Vector2(19, -122)
	glow.size = Vector2(6, 2)
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.material = mat
	glow.visible = on
	add_child(glow)
	if Engine.is_editor_hint():
		return
	lamp = Lamp.new()
	lamp.position = Vector2(22, -118)
	lamp.radius = 240.0
	lamp.strength = 0.85
	lamp.color = SODIUM
	lamp.energy = 2.0
	lamp.height = 60.0
	lamp.shadow_enabled = true
	lamp.shadow_color = Color(0, 0, 0, 0.85)
	lamp.flicker = "sodium" if dying else "none"
	lamp.lit = on
	add_child(lamp)
	# The pool: an oval of light laid on the pavement and the road, bright to
	# a visible edge. Standing in it, you're lit (it counts for stealth).
	pool = Lamp.new()
	pool.position = Vector2(22, 12)
	pool.scale = Vector2(1.0, 0.42)
	pool.radius = 190.0
	pool.falloff = "pool"
	pool.strength = 0.55
	pool.color = SODIUM.lerp(Color.WHITE, 0.12)
	pool.energy = 2.0
	pool.height = 120.0             # high: flat, even light on the ground, not raking
	pool.lit = on
	add_child(pool)


## A dying lamp's pool dips with it (its own flicker would fall out of step).
func _process(_delta: float) -> void:
	if not dying or lamp == null or pool == null:
		return
	pool.energy = 2.0 * lamp.energy / 2.0
