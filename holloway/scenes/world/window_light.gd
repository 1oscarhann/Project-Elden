@tool
class_name WindowLight
extends Node2D
## Somebody's still in: a lit window. The darkness (CanvasModulate) would crush
## light baked into a texture, so a lit window is an unshaded additive glow
## over the window art plus a Lamp spilling out of it.
## The node's position is the window's top-left; `size` its glass.

const COLORS := {
	"warm": Color(0.95, 0.74, 0.45),
	"tv": Color(0.55, 0.66, 0.9),
	"candle": Color(1.0, 0.7, 0.36),
	"panel": Color(0.78, 0.84, 0.9),       # a bus stop ad panel, still lit
}

@export var size := Vector2(24, 40)
@export_enum("warm", "tv", "candle", "panel") var kind := "warm"
@export var glow := 0.32
@export var spill := 0.6


func _ready() -> void:
	var col: Color = COLORS[kind]
	var r := ColorRect.new()
	r.size = size
	r.color = Color(col, glow)
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	r.material = mat
	add_child(r)
	if Engine.is_editor_hint():
		return
	var l := Lamp.new()
	l.position = size * 0.5 + Vector2(0, size.y * 0.3)
	l.radius = maxf(size.x, size.y) * 2.2
	l.strength = 0.35
	l.color = col
	l.energy = spill
	l.height = 20.0
	l.flicker = {"tv": "tv", "candle": "candle", "panel": "sodium"}.get(kind, "none")
	add_child(l)
