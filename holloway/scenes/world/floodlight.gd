@tool
class_name Floodlight
extends Node2D
## A floodlight stand at the line's checkpoint. The node sits at the foot of
## the pole; the art is line/floodlight (40x112, lens anchor in its .json).
## Hard white light that throws shadows, and a wide bright pool on the road:
## stand in it and everyone sees you. aim: which way the head is tipped.

const ART := "res://art/line/floodlight"
const WHITE := Color(0.9, 0.95, 1.0)

@export var on := true
@export var aim := 1

## On before the alarm (CampAlarm puts every floodlight on, then back).
var _before_alarm := true
var _alarmed := false

var lamp: Lamp
var pool: Lamp
var _lenses: Array[ColorRect] = []


func _ready() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(ART + ".json"))
	var spec: Dictionary = d if d is Dictionary else {"size": [40, 112], "lens": [18, 14]}
	var size: Array = spec.size
	var lens: Array = spec.lens
	# Everything on a rig mirrored by aim, so the head tips the right way.
	var rig := Node2D.new()
	rig.scale.x = -1.0 if aim < 0 else 1.0
	add_child(rig)
	var top := -float(size[1])
	var s := Sprite2D.new()
	s.texture = load(ART + ".tres")
	s.centered = false
	s.position = Vector2(-float(lens[0]), top)
	rig.add_child(s)
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for dx in [-10.0, 5.0]:
		var g := ColorRect.new()
		g.color = WHITE
		g.size = Vector2(7, 2)
		g.position = Vector2(dx, top + 13.0)
		g.material = mat
		rig.add_child(g)
		_lenses.append(g)
	if Engine.is_editor_hint():
		_apply()
		return
	add_to_group("floodlights")
	lamp = Lamp.new()
	lamp.position = Vector2(4.0, top + 16.0)
	lamp.radius = 380.0
	lamp.strength = 1.0
	lamp.color = WHITE
	lamp.energy = 3.4
	lamp.height = 70.0
	lamp.shadow_enabled = true
	lamp.shadow_color = Color(0, 0, 0, 0.9)
	rig.add_child(lamp)
	pool = Lamp.new()
	pool.position = Vector2(70.0, 22.0)
	pool.scale = Vector2(1.0, 0.42)
	pool.radius = 240.0
	pool.falloff = "pool"
	pool.strength = 0.8
	pool.color = WHITE
	pool.energy = 3.0
	pool.height = 120.0
	rig.add_child(pool)
	_apply()


func set_on(value: bool) -> void:
	on = value
	_apply()
	if on and is_inside_tree() and not Engine.is_editor_hint():
		AudioDirector.play_at("clunk", global_position + Vector2(0, -60), -4.0)


## The camp's alarm: every flood on; when it's over, back as they were.
func set_alarm(alarmed: bool) -> void:
	if alarmed == _alarmed:
		return
	_alarmed = alarmed
	if alarmed:
		_before_alarm = on
		if not on:
			set_on(true)
	elif on != _before_alarm:
		set_on(_before_alarm)


func _apply() -> void:
	for g in _lenses:
		g.visible = on
	for l in [lamp, pool]:
		if l != null:
			l.set_lit(on)
