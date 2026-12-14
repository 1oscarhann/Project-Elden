class_name CameraZone
extends Node2D
## A rectangle that tells the camera how to frame things while the player's in it.
##   limits   (default) the camera follows the player but never shows past the rect
##   fixed    the camera holds still on fixed_center (a house cross-section:
##            the whole building in shot, like a stage)
##   zoom     2: closer in (a cross-section's inside filling the screen)
## The highest priority zone containing the player wins. Rect is from the node.

@export var size := Vector2(640, 360)
@export var fixed := false
## Relative to the node.
@export var fixed_center := Vector2.ZERO
@export var priority := 0
## Whole-number zoom while the player's in it (1: none).
@export var zoom := 1


func _ready() -> void:
	add_to_group("camera_zones")


func rect() -> Rect2:
	return Rect2(global_position, size)


func contains(p: Vector2) -> bool:
	return rect().has_point(p)


func center_global() -> Vector2:
	return global_position + fixed_center
