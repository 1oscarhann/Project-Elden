@tool
class_name StreetLight
extends Node2D
## A sodium streetlight. The node sits at the foot of the pole; the art is
## street/streetlight (40x140, lens at 28..36, 18). Two lights: the lamp
## itself (casts shadows: cars and bins throw dark onto the pavement) and a
## soft pool on the ground.

const SODIUM := Color(1.0, 0.68, 0.36)

@export var on := true
@export var dying := false            # flickers

var lamp: Lamp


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
	lamp.radius = 200.0
	lamp.strength = 0.85
	lamp.color = SODIUM
	lamp.energy = 1.6
	lamp.height = 60.0
	lamp.shadow_enabled = true
	lamp.shadow_color = Color(0, 0, 0, 0.85)
	lamp.flicker = "sodium" if dying else "none"
	lamp.lit = on
	add_child(lamp)
	var pool := Lamp.new()
	pool.position = Vector2(22, -6)
	pool.radius = 96.0
	pool.strength = 0.0
	pool.color = SODIUM
	pool.energy = 0.8
	pool.height = 8.0
	pool.lit = on
	add_child(pool)
