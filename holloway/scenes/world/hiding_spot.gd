class_name HidingSpot
extends Area2D
## Somewhere to disappear (Night Shift's HidingSpot, generalised):
##   car           crouched down behind a parked car (Mae drawn behind it)
##   doorway       pressed into a dark door recess
##   under_stairs  the cupboard under the stairs
##   cupboard      a wardrobe / a cupboard
## Hidden and quiet, zombies lose you. Unless one watched you go in.

@export_enum("car", "doorway", "under_stairs", "cupboard") var kind := "doorway"
## Where Mae goes, and where she comes back out (relative).
@export var hide_offset := Vector2.ZERO
@export var exit_offset := Vector2.ZERO
## z_index while hidden: below the thing hiding her.
@export var hidden_z := -1
@export var face := 1
@export var sound := ""
@export var reach := Vector2(28, 36)

var occupant: Node = null


func _ready() -> void:
	add_to_group("hiding_spots")
	AreaShape.ensure(self, reach)
	collision_layer = Layers.INTERACT
	collision_mask = 0
	monitoring = false


func occupied() -> bool:
	return occupant != null


func can_interact(_p: Node) -> bool:
	return occupant == null


func prompt_position() -> Vector2:
	return global_position + Vector2(0, -30)


func interact(p: Node) -> void:
	(p as Player).hide.hide_in(self)


func hide_global() -> Vector2:
	return global_position + hide_offset


func exit_global() -> Vector2:
	return global_position + exit_offset
