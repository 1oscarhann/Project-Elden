class_name AmmoPips
extends Node2D
## What's left in a gun, shown only while you aim it: tiny pixel cartridges
## in a short arc by the aim, one per round loaded. No HUD otherwise. With
## one bullet, that's one cartridge. With none, nothing shows (and the gun
## just clicks: Weapon.fire).
##
## Built in Phase 2 for the pistol you get much later; nothing uses it yet
## but the smoke test. Lives in the world, by the hand (a child of whoever
## aims), unshaded so it reads in the dark.

const BRASS := Color(0.74, 0.66, 0.46)
const TIP := Color(0.52, 0.5, 0.48)
const RIM := Color(0.08, 0.07, 0.06)
## The arc: cartridges step up and back from the aim, 3 px apart.
const STEP := Vector2(-3.0, -2.0)

var weapon: Weapon = null
var aiming := false


func _ready() -> void:
	z_index = 6
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	visible = false


## Show the rounds of `w` (call every time it changes, or each frame).
func show_for(w: Weapon) -> void:
	weapon = w
	aiming = true
	visible = w != null
	queue_redraw()


func hide_pips() -> void:
	aiming = false
	visible = false


## How many cartridges are drawn right now (tests).
func shown() -> int:
	return weapon.rounds if visible and weapon != null else 0


func _draw() -> void:
	if weapon == null:
		return
	for i in weapon.rounds:
		# A slight curve: each one a little further round than the last.
		var p := (STEP * i + Vector2(0, i * i * 0.15)).round()
		draw_rect(Rect2(p + Vector2(-1, -2), Vector2(3, 6)), RIM)
		draw_rect(Rect2(p, Vector2(1, 3)), BRASS)
		draw_rect(Rect2(p + Vector2(0, -1), Vector2(1, 1)), TIP)
